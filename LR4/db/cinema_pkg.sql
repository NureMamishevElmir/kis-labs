-- Серверна частина ЛР4: «пакет» CINEMA_PKG у PostgreSQL – схема cinema_pkg
-- (створено в ЛР2, п. 3.4.2). Виконується від імені власника бази даних cinema.

-- ===== специфікація: схема, константа, виключення =====
-- пакет у PostgreSQL замінює схема: її об'єкти викликаються як cinema_pkg.ім'я
CREATE SCHEMA cinema_pkg;
COMMENT ON SCHEMA cinema_pkg IS 'Підпрограми онлайн-кінотеатру (аналог пакета CINEMA_PKG)';

-- константа
CREATE FUNCTION cinema_pkg.c_min_licenses() RETURNS INTEGER IMMUTABLE LANGUAGE sql AS 'SELECT 10';

-- користувацькі виключення: ім'я і пов'язаний з ним код помилки сервера (аналог PRAGMA EXCEPTION_INIT)
CREATE TABLE cinema_pkg.exceptions (
  name     VARCHAR(20) PRIMARY KEY,
  sqlstate CHAR(5) NOT NULL UNIQUE,
  message  VARCHAR(60)
);
INSERT INTO cinema_pkg.exceptions VALUES
  ('e_no_film',     'E2020', 'Фільм не знайдено'),
  ('e_negative',    'E2021', 'Негативна ціна'),
  ('e_big_cut',     'E2022', 'Зниження ціни більше, ніж на 50%'),
  ('e_rise',        'E2023', 'Подорожчання'),
  ('e_no_need',     'E2024', 'Знижка не потрібна'),
  ('e_more_cut',    'E2025', 'Збільшити знижку на 10%'),
  ('e_no_licenses', 'E2030', 'Не вистачає ліцензій'),
  ('e_bad_percent', 'E2031', 'Знижка має бути від 1 до 99 %');

-- збудження виключення пакета за ім'ям
CREATE FUNCTION cinema_pkg.raise_exc(p_name VARCHAR, p_message TEXT DEFAULT NULL) RETURNS VOID
LANGUAGE plpgsql AS $$
DECLARE
  e cinema_pkg.exceptions%ROWTYPE;
BEGIN
  SELECT * INTO STRICT e FROM cinema_pkg.exceptions WHERE name = p_name;
  RAISE EXCEPTION '%', COALESCE(p_message, e.message) USING ERRCODE = e.sqlstate;
END;
$$;

-- ===== функції та процедури =====
-- функції
CREATE FUNCTION cinema_pkg.less_than_avg() RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
  n INTEGER;
BEGIN
  SELECT COUNT(*) INTO n FROM films WHERE price < (SELECT AVG(price) FROM films);
  RETURN n;
END;
$$;

CREATE FUNCTION cinema_pkg.count_films(p_price films.price%TYPE) RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
  n INTEGER;
BEGIN
  SELECT COUNT(*) INTO n FROM films WHERE price < p_price;
  RETURN n;
END;
$$;

CREATE FUNCTION cinema_pkg.genre_studios(p_genre genres.name%TYPE) RETURNS VARCHAR
LANGUAGE plpgsql AS $$
DECLARE
  res VARCHAR(1000);
  s   RECORD;
BEGIN
  FOR s IN SELECT DISTINCT f.studio FROM films f JOIN genres g ON g.genre_id = f.genre_id
            WHERE g.name = p_genre ORDER BY f.studio LOOP
    res := CASE WHEN res IS NULL THEN s.studio ELSE res || ', ' || s.studio END;
  END LOOP;
  RETURN res;
END;
$$;

-- процедури
CREATE PROCEDURE cinema_pkg.insert_genre(p_name genres.name%TYPE, p_info genres.info%TYPE DEFAULT 'Новий жанр')
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO genres VALUES (nextval('genre_seq'), p_name, p_info);
END;
$$;

CREATE PROCEDURE cinema_pkg.ins_rental(p_order NUMERIC, p_film_id NUMERIC, p_quantity INTEGER DEFAULT 1,
                                       p_date TIMESTAMP DEFAULT LOCALTIMESTAMP(0))
LANGUAGE plpgsql AS $$
DECLARE
  v_lic films.licenses%TYPE;
BEGIN
  SELECT licenses INTO v_lic FROM films WHERE film_id = p_film_id FOR UPDATE;
  IF NOT FOUND THEN
    PERFORM cinema_pkg.raise_exc('e_no_film', 'Фільм ' || p_film_id || ' не знайдено');
  ELSIF v_lic < p_quantity THEN
    PERFORM cinema_pkg.raise_exc('e_no_licenses',
      'Не вистачає ' || (p_quantity - v_lic) || ' ліцензій фільму ' || p_film_id);
  END IF;
  UPDATE films SET licenses = licenses - p_quantity WHERE film_id = p_film_id;
  INSERT INTO rentals VALUES (nextval('rental_seq'), p_order, p_film_id, p_date, p_quantity);
END;
$$;

CREATE PROCEDURE cinema_pkg.set_discount(p_film_id films.film_id%TYPE, p_percent NUMERIC)
LANGUAGE plpgsql AS $$
BEGIN
  IF p_percent IS NULL OR p_percent <= 0 OR p_percent >= 100 THEN
    PERFORM cinema_pkg.raise_exc('e_bad_percent');
  END IF;
  UPDATE films SET description = 'Знижка ' || p_percent || ' %' WHERE film_id = p_film_id;
  IF NOT FOUND THEN
    PERFORM cinema_pkg.raise_exc('e_no_film', 'Фільм ' || p_film_id || ' не знайдено');
  END IF;
END;
$$;

CREATE PROCEDURE cinema_pkg.change_price(p_film_id films.film_id%TYPE, p_delta NUMERIC)
LANGUAGE plpgsql AS $$
DECLARE
  v_price films.price%TYPE;
  v_lic   films.licenses%TYPE;
  v_new   NUMERIC;
BEGIN
  SELECT price, licenses INTO v_price, v_lic FROM films WHERE film_id = p_film_id;
  IF NOT FOUND THEN
    PERFORM cinema_pkg.raise_exc('e_no_film', 'Фільм ' || p_film_id || ' не знайдено');
  END IF;
  v_new := v_price - p_delta;
  IF v_new < 0 THEN
    PERFORM cinema_pkg.raise_exc('e_negative');
  ELSIF v_new < v_price / 2 THEN
    PERFORM cinema_pkg.raise_exc('e_big_cut');
  ELSIF v_new > v_price THEN
    PERFORM cinema_pkg.raise_exc('e_rise');
  ELSIF v_lic < cinema_pkg.c_min_licenses() THEN
    PERFORM cinema_pkg.raise_exc('e_no_need');
  ELSIF v_lic > 100 AND p_delta BETWEEN v_price * 0.3 AND v_price * 0.5 THEN
    PERFORM cinema_pkg.raise_exc('e_more_cut');
  END IF;
  UPDATE films SET price = v_new WHERE film_id = p_film_id;
END;
$$;

-- підпрограми з курсорами
CREATE PROCEDURE cinema_pkg.list_films()
LANGUAGE plpgsql AS $$
DECLARE
  list_f VARCHAR(2000);
  g RECORD;
  f RECORD;
BEGIN
  DELETE FROM list_genre;
  FOR g IN SELECT genre_id, name FROM genres ORDER BY genre_id LOOP
    list_f := '';
    FOR f IN SELECT title, price, licenses FROM films WHERE genre_id = g.genre_id ORDER BY title LOOP
      list_f := list_f || f.title || '/' || f.price || '/' || f.licenses || '; ';
    END LOOP;
    INSERT INTO list_genre VALUES (g.genre_id, g.name, COALESCE(NULLIF(list_f, ''), '(немає фільмів)'));
  END LOOP;
END;
$$;

CREATE PROCEDURE cinema_pkg.fill_purchase()
LANGUAGE plpgsql AS $$
DECLARE
  c_films CURSOR FOR SELECT studio, title, price FROM films;
BEGIN
  DELETE FROM purchase;
  FOR r IN c_films LOOP
    INSERT INTO purchase VALUES (r.studio, r.title, r.price,
      CASE WHEN r.price > 100 THEN 10 WHEN r.price > 50 THEN 20 ELSE 30 END);
  END LOOP;
END;
$$;
