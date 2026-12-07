--@@ 01 CINEMA | Приклад 3. Анонімний блок з курсором
CREATE TABLE result (
  name VARCHAR(30),
  val  NUMERIC(10,2)
);

DO $$
DECLARE
  res result.val%TYPE;
  n1  films.title%TYPE;
  n2  films.price%TYPE;
  n3  films.licenses%TYPE;
  c11 CURSOR FOR SELECT title, price, licenses FROM films;
BEGIN
  OPEN c11;
  LOOP
    FETCH c11 INTO n1, n2, n3;
    EXIT WHEN NOT FOUND;
    res := n2 * n3;               -- вартість усіх доступних ліцензій фільму
    IF res > 5000 THEN
      INSERT INTO result VALUES (n1, res);
    END IF;
  END LOOP;
  CLOSE c11;
  COMMIT;
END;
$$;

SELECT name, val FROM result ORDER BY val DESC;

--@@ 02 CINEMA | Приклад 4. Процедура LIST_FILMS з явними курсорами
CREATE TABLE list_genre (
  genre_id      NUMERIC(4) NOT NULL PRIMARY KEY,
  name          VARCHAR(20),
  list_of_films VARCHAR(2000)
);

CREATE OR REPLACE PROCEDURE list_films()
LANGUAGE plpgsql AS $$
DECLARE
  -- курсор для отримання всього переліку жанрів
  list_g CURSOR FOR
    SELECT genre_id, name FROM genres;
  -- параметризований курсор: фільми заданого жанру
  l_films CURSOR (genre_n1 NUMERIC) FOR
    SELECT title, price, licenses FROM films WHERE genre_id = genre_n1;
  genre_id1  genres.genre_id%TYPE;
  name1      genres.name%TYPE;
  title1     films.title%TYPE;
  licenses1  films.licenses%TYPE;
  price1     films.price%TYPE;
  list_f     VARCHAR(2000);
BEGIN
  DELETE FROM list_genre;
  OPEN list_g;
  LOOP
    FETCH list_g INTO genre_id1, name1;
    EXIT WHEN NOT FOUND;
    OPEN l_films(genre_id1);
    list_f := '';
    LOOP
      FETCH l_films INTO title1, price1, licenses1;
      EXIT WHEN NOT FOUND;
      list_f := list_f || title1 || '/' || price1 || '/' || licenses1 || '; ';
    END LOOP;
    CLOSE l_films;
    INSERT INTO list_genre VALUES (genre_id1, name1, list_f);
  END LOOP;
  CLOSE list_g;
  COMMIT;
END;
$$;

CALL list_films();

SELECT genre_id, name, list_of_films FROM list_genre ORDER BY genre_id;

--@@ 03 CINEMA | Процедура LIST_FILMS2 з курсорними циклами FOR
CREATE OR REPLACE PROCEDURE list_films2()
LANGUAGE plpgsql AS $$
DECLARE
  l_films CURSOR (genre_n1 NUMERIC) FOR
    SELECT title, price, licenses FROM films WHERE genre_id = genre_n1 ORDER BY title;
  list_f VARCHAR(2000);
  g      RECORD;
BEGIN
  DELETE FROM list_genre;
  -- курсорний цикл за запитом (неявний курсор)
  FOR g IN SELECT genre_id, name FROM genres ORDER BY genre_id LOOP
    list_f := '';
    -- курсорний цикл з явним параметризованим курсором: OPEN/FETCH/CLOSE виконуються автоматично
    FOR f IN l_films(g.genre_id) LOOP
      list_f := list_f || f.title || '/' || f.price || '/' || f.licenses || '; ';
    END LOOP;
    -- у PostgreSQL порожній рядок '' не є NULL, тому COALESCE(NULLIF(...))
    INSERT INTO list_genre VALUES (g.genre_id, g.name, COALESCE(NULLIF(list_f, ''), '(немає фільмів)'));
  END LOOP;
  COMMIT;
END;
$$;

CALL list_films2();

SELECT genre_id, name, list_of_films FROM list_genre ORDER BY genre_id;

--@@ 04 CINEMA | 2.3.1 (варіант 1) Процедура SET_DISCOUNT з контролем параметрів
CREATE OR REPLACE PROCEDURE set_discount(p_film_id films.film_id%TYPE,
                                         p_percent NUMERIC)
LANGUAGE plpgsql AS $$
BEGIN
  IF p_percent IS NULL OR p_percent <= 0 OR p_percent >= 100 THEN
    -- власне виключення: код SQLSTATE 'E0031' (аналог e_bad_percent EXCEPTION)
    RAISE EXCEPTION USING ERRCODE = 'E0031';
  END IF;
  UPDATE films
     SET description = 'Знижка ' || p_percent || ' %'
   WHERE film_id = p_film_id;
  IF NOT FOUND THEN
    RAISE NO_DATA_FOUND;
  END IF;
  RAISE NOTICE 'Фільм %: записано «Знижка % %%»', p_film_id, p_percent;
EXCEPTION
  WHEN SQLSTATE 'E0031' THEN
    RAISE NOTICE 'Помилка: знижка має бути від 1 до 99 %%, передано %', COALESCE(p_percent::TEXT, 'NULL');
  WHEN NO_DATA_FOUND THEN
    RAISE NOTICE 'Помилка: фільм з кодом % не знайдено', p_film_id;
END;
$$;

CALL set_discount(5, 20);
CALL set_discount(p_film_id => 12, p_percent => 10);
CALL set_discount(5, 150);
CALL set_discount(99, 10);

SELECT film_id, title, description FROM films WHERE film_id IN (5, 12) ORDER BY film_id;

--@@ 05 CINEMA | 2.3.2 (варіант 1) Функція GENRE_STUDIOS_STR – рядок через кому
CREATE OR REPLACE FUNCTION genre_studios_str(p_genre genres.name%TYPE)
RETURNS VARCHAR
LANGUAGE plpgsql AS $$
DECLARE
  c_studios CURSOR FOR
    SELECT DISTINCT f.studio
      FROM films f JOIN genres g ON g.genre_id = f.genre_id
     WHERE g.name = p_genre
     ORDER BY f.studio;
  res VARCHAR(1000);
BEGIN
  FOR s IN c_studios LOOP
    -- NULL || 'текст' у PostgreSQL дає NULL, тому перший елемент присвоюємо окремо
    res := CASE WHEN res IS NULL THEN s.studio ELSE res || ', ' || s.studio END;
  END LOOP;
  RETURN res;
END;
$$;

SELECT name AS genre, genre_studios_str(name) AS studios FROM genres ORDER BY genre_id;

SELECT genre_studios_str('Комедія') AS studios;

--@@ 06 CINEMA | 2.3.3 (варіант 1) Процедура закупівлі FILL_PURCHASE з курсором
CREATE TABLE purchase (
  studio VARCHAR(20),
  title  VARCHAR(30),
  price  NUMERIC(10,2),
  amount INTEGER
);

CREATE OR REPLACE PROCEDURE fill_purchase()
LANGUAGE plpgsql AS $$
DECLARE
  c_films CURSOR FOR
    SELECT studio, title, price FROM films ORDER BY studio, title;
  r      RECORD;
  amount purchase.amount%TYPE;
  cnt    INTEGER := 0;
BEGIN
  DELETE FROM purchase;
  OPEN c_films;
  LOOP
    FETCH c_films INTO r;
    EXIT WHEN NOT FOUND;
    -- пороги з методичних вказівок (1000 / 500) зменшено в 10 разів відповідно до цін оренди
    IF r.price > 100 THEN
      amount := 10;
    ELSIF r.price > 50 THEN
      amount := 20;
    ELSE
      amount := 30;
    END IF;
    INSERT INTO purchase VALUES (r.studio, r.title, r.price, amount);
    cnt := cnt + 1;
  END LOOP;
  RAISE NOTICE 'До таблиці закупівлі додано рядків: %', cnt;
  CLOSE c_films;
  COMMIT;
END;
$$;

CALL fill_purchase();

SELECT studio, title, price, amount FROM purchase ORDER BY price DESC;

--@@ 07 CINEMA | 3.3.1 Аналог пакета без тіла RENT_DATA
-- окрема схема відіграє роль простору імен пакета
CREATE SCHEMA rent_data;

-- константи пакета
CREATE FUNCTION rent_data.min_licenses() RETURNS INTEGER     -- мінімальна оптова закупівля ліцензій
  IMMUTABLE LANGUAGE sql AS 'SELECT 10';
CREATE FUNCTION rent_data.work_host() RETURNS INET           -- машина, з якої дозволено додавати фільми
  IMMUTABLE LANGUAGE sql AS $$SELECT '127.0.0.1'::INET$$;

-- глобальна змінна сесії max_price: параметр конфігурації rent_data.max_price, початкове значення 150
CREATE FUNCTION rent_data.max_price() RETURNS REAL
  STABLE LANGUAGE sql AS $$SELECT COALESCE(NULLIF(current_setting('rent_data.max_price', TRUE), ''), '150.00')::REAL$$;
CREATE FUNCTION rent_data.set_max_price(p REAL) RETURNS VOID
  LANGUAGE sql AS $$SELECT set_config('rent_data.max_price', p::TEXT, FALSE)$$;

-- користувацьке виключення пакета not_type_storage: ім'я – код SQLSTATE E0013
CREATE FUNCTION rent_data.not_type_storage() RETURNS TEXT
  IMMUTABLE LANGUAGE sql AS $$SELECT 'E0013'$$;

DO $$
BEGIN
  RAISE NOTICE 'min_licenses = %', rent_data.min_licenses();
  RAISE NOTICE 'max_price    = %', rent_data.max_price();
  PERFORM rent_data.set_max_price(200);   -- змінна зберігає значення до кінця сесії
END;
$$;

DO $$
BEGIN
  RAISE NOTICE 'max_price після зміни в попередньому блоці = %', rent_data.max_price();
END;
$$;

-- збудження і перехоплення виключення пакета
DO $$
BEGIN
  RAISE EXCEPTION 'Невідомий спосіб зберігання ліцензій' USING ERRCODE = rent_data.not_type_storage();
EXCEPTION
  WHEN SQLSTATE 'E0013' THEN
    RAISE NOTICE 'Перехоплено виключення not_type_storage (%): %', SQLSTATE, SQLERRM;
END;
$$;

--@@ 08 CINEMA | 3.3.2 Процедура ADD_FILM з обмеженням користувача і машини
CREATE TABLE audit_pi_exc (
  num_pp     NUMERIC(5) NOT NULL PRIMARY KEY,
  user_name  VARCHAR(20),
  date_in    VARCHAR(25),
  table_name VARCHAR(20),
  terminal   VARCHAR(30)
);

CREATE SEQUENCE pi_exc;
CREATE SEQUENCE film_seq START WITH 14;

-- як визначається машина клієнта
SELECT inet_client_addr() AS client_addr, inet_server_addr() AS server_addr, current_user AS db_user;

CREATE OR REPLACE PROCEDURE add_film(title1 VARCHAR, price1 NUMERIC, licenses1 NUMERIC,
                                     studio1 VARCHAR, genre_id1 NUMERIC,
                                     description1 VARCHAR DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
  term INET := inet_client_addr();    -- IP-адреса машини клієнта
BEGIN
  IF term IS DISTINCT FROM rent_data.work_host() THEN
    RAISE EXCEPTION USING ERRCODE = 'E0010';       -- not_terminal
  ELSIF current_user <> 'cinema' THEN
    RAISE EXCEPTION USING ERRCODE = 'E0011';       -- not_user
  END IF;
  INSERT INTO films (film_id, genre_id, title, price, licenses, studio, description)
  VALUES (nextval('film_seq'), genre_id1, title1, price1, licenses1, studio1, description1);
EXCEPTION
  WHEN SQLSTATE 'E0010' OR SQLSTATE 'E0011' THEN
    INSERT INTO audit_pi_exc VALUES
      (nextval('pi_exc'), current_user, TO_CHAR(LOCALTIMESTAMP, 'DD:MM:YY:HH24:MI:SS'), 'FILMS', host(term));
END;
$$;

-- за замовчуванням EXECUTE має PUBLIC; право залишається лише у власника
-- (суперкористувач postgres може викликати процедуру без окремого дозволу)
REVOKE EXECUTE ON PROCEDURE add_film FROM PUBLIC;

-- виклик з робочої машини (сервер БД) під користувачем cinema
CALL add_film('Аватар', 109, 60, '20th Century', 2, 'Світ Пандори');

SELECT film_id, title, price, licenses, studio FROM films WHERE film_id >= 14;
SELECT * FROM audit_pi_exc ORDER BY num_pp;

--@@ 09 POSTGRES | 3.3.2 Виклик ADD_FILM іншим користувачем (postgres)
SELECT current_user AS db_user, inet_client_addr() AS client_addr;

CALL add_film('Гладіатор', 79, 30, 'DreamWorks', 1);

--@@ 10 HOST | 3.3.2 Виклик ADD_FILM з іншої машини (клієнт Windows)
-- див. src/remote_call.py

--@@ 11 CINEMA | 3.3.2 Результат викликів ADD_FILM
SELECT film_id, title, price, licenses, studio FROM films WHERE film_id >= 14 ORDER BY film_id;
SELECT * FROM audit_pi_exc ORDER BY num_pp;

--@@ 12 CINEMA | 3.3.3 Процедура DISCOUNT з генерацією помилок сервера
CREATE OR REPLACE PROCEDURE discount(g_name VARCHAR, price1 NUMERIC)
LANGUAGE plpgsql AS $$
DECLARE
  film_id1   films.film_id%TYPE;
  price_g    films.price%TYPE;
  licenses_g films.licenses%TYPE;
BEGIN
  SELECT film_id, price, licenses INTO STRICT film_id1, price_g, licenses_g
    FROM films
   WHERE UPPER(title) LIKE '%' || UPPER(g_name) || '%'
   LIMIT 1;
  IF (price_g * 0.5 > price_g - price1 AND licenses_g < 10) THEN
    RAISE EXCEPTION USING ERRCODE = 'E0003';        -- big_disc
  ELSIF (price_g * 0.9 < price_g - price1 AND licenses_g > 100) THEN
    RAISE EXCEPTION USING ERRCODE = 'E0002';        -- low_disc
  END IF;
  UPDATE films SET price = price - price1 WHERE film_id = film_id1;
EXCEPTION
  -- аналог RAISE_APPLICATION_ERROR: помилка з власним кодом і текстом повертається клієнту
  WHEN SQLSTATE 'E0002' THEN
    RAISE EXCEPTION 'Мала знижка' USING ERRCODE = 'E2002';
  WHEN SQLSTATE 'E0003' THEN
    RAISE EXCEPTION 'Велика знижка' USING ERRCODE = 'E2003';
  WHEN NO_DATA_FOUND THEN
    RAISE EXCEPTION 'Такий фільм не існує' USING ERRCODE = 'E2001';
END;
$$;

SELECT film_id, title, price, licenses FROM films WHERE film_id IN (4, 7, 9) ORDER BY film_id;

-- код помилки сервера показуємо разом з текстом
\set VERBOSITY verbose
-- Маска: 0 ліцензій, знижка 25 з 39 (> 50 %)
CALL discount('маска', 25);
-- Дюна: 120 ліцензій, знижка 5 з 119 (< 10 %)
CALL discount('Дюна', 5);
CALL discount('Аватар 2', 10);
\set VERBOSITY default
CALL discount('Аватар 2', 10);
-- допустима знижка
CALL discount('інтерстеллар', 20);

SELECT film_id, title, price, licenses FROM films WHERE film_id IN (4, 7, 9) ORDER BY film_id;

--@@ 13 CINEMA | 3.3.4 Процедура оптової закупівлі BUY_LICENSES з RAISE
CREATE SEQUENCE buy_cur;
CREATE SEQUENCE opt_cur;
CREATE SEQUENCE order_seq START WITH 3000;

CREATE TABLE opt_audit (
  opt_id  NUMERIC(3) PRIMARY KEY,
  film_id NUMERIC(5) NOT NULL,
  info    VARCHAR(20)
);

CREATE TABLE retail_buy (
  buy_id   NUMERIC(5) NOT NULL PRIMARY KEY,
  film_id  NUMERIC(5),
  quantity NUMERIC(5),
  date_buy TIMESTAMP(0),
  seller   VARCHAR(20)
);

CREATE OR REPLACE PROCEDURE buy_licenses(film_id1 NUMERIC, quantity1 NUMERIC)
LANGUAGE plpgsql AS $$
DECLARE
  lic films.licenses%TYPE;
BEGIN
  IF quantity1 < rent_data.min_licenses() THEN
    RAISE EXCEPTION USING ERRCODE = 'E0012';   -- small_quantity: це не опт
  END IF;
  -- UPDATE неіснуючого рядка не збуджує NO_DATA_FOUND, тому спочатку SELECT INTO STRICT
  SELECT licenses INTO STRICT lic FROM films WHERE film_id = film_id1;
  UPDATE films SET licenses = licenses - quantity1 WHERE film_id = film_id1;
  INSERT INTO rentals VALUES (nextval('rental_seq'), nextval('order_seq'), film_id1, LOCALTIMESTAMP(0), quantity1);
  RAISE NOTICE 'Оптова оренда: фільм %, % ліцензій', film_id1, quantity1;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    INSERT INTO opt_audit VALUES (nextval('opt_cur'), film_id1, 'Немає такого фільму');
  WHEN SQLSTATE 'E0012' THEN
    INSERT INTO retail_buy VALUES (nextval('buy_cur'), film_id1, quantity1, LOCALTIMESTAMP(0), current_user);
END;
$$;

CALL buy_licenses(4, 20);
CALL buy_licenses(5, 3);
CALL buy_licenses(99, 15);

SELECT film_id, title, licenses FROM films WHERE film_id IN (4, 5);
SELECT * FROM rentals WHERE order_no >= 3000;
SELECT * FROM retail_buy;
SELECT * FROM opt_audit;

--@@ 14 CINEMA | 3.4.1 Процедура зміни вартості CHANGE_PRICE з виключеннями
CREATE OR REPLACE PROCEDURE change_price(p_film_id films.film_id%TYPE, p_delta NUMERIC)
LANGUAGE plpgsql AS $$
DECLARE
  v_price    films.price%TYPE;
  v_licenses films.licenses%TYPE;
  v_new      NUMERIC;
BEGIN
  BEGIN
    SELECT price, licenses INTO STRICT v_price, v_licenses FROM films WHERE film_id = p_film_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN RAISE EXCEPTION 'Фільм не знайдено' USING ERRCODE = 'E2020';
  END;
  v_new := v_price - p_delta;
  IF v_new < 0 THEN
    RAISE EXCEPTION 'Негативна ціна' USING ERRCODE = 'E2021';
  ELSIF v_new < v_price / 2 THEN
    RAISE EXCEPTION 'Зниження ціни більше, ніж на 50%%' USING ERRCODE = 'E2022';
  ELSIF v_new > v_price THEN
    RAISE EXCEPTION 'Подорожчання' USING ERRCODE = 'E2023';
  ELSIF v_licenses < 10 THEN
    RAISE EXCEPTION 'Знижка не потрібна' USING ERRCODE = 'E2024';
  ELSIF v_licenses > 100 AND p_delta BETWEEN v_price * 0.3 AND v_price * 0.5 THEN
    RAISE EXCEPTION 'Збільшити знижку на 10%%' USING ERRCODE = 'E2025';
  END IF;
  UPDATE films SET price = v_new WHERE film_id = p_film_id;
  RAISE NOTICE 'Ціну фільму % змінено: % -> %', p_film_id, v_price, v_new;
END;
$$;

-- перевірка всіх ситуацій; SQLSTATE і SQLERRM перехоплених виключень
DO $$
DECLARE
  c RECORD;
BEGIN
  FOR c IN SELECT * FROM (VALUES (1, 100), (1, 50), (1, -10), (9, 5),
                                 (7, 40), (99, 5), (2, 10)) AS v(film, delta) LOOP
    BEGIN
      CALL change_price(c.film, c.delta);
    EXCEPTION
      WHEN OTHERS THEN
        RAISE NOTICE 'change_price(%, %): SQLSTATE=% %', c.film, c.delta, SQLSTATE, SQLERRM;
    END;
  END LOOP;
END;
$$;

-- необроблене виключення повертається клієнту як помилка з кодом E202x
\set VERBOSITY verbose
CALL change_price(3, 70);
\set VERBOSITY default

SELECT film_id, title, price, licenses FROM films WHERE film_id IN (1, 2, 3, 7, 9) ORDER BY film_id;

--@@ 15 CINEMA | 3.4.2 Специфікація «пакета» CINEMA_PKG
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

SELECT * FROM cinema_pkg.exceptions ORDER BY sqlstate;

--@@ 16 CINEMA | 3.4.2 Підпрограми «пакета» CINEMA_PKG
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

SELECT p.proname AS name,
       CASE p.prokind WHEN 'f' THEN 'FUNCTION' ELSE 'PROCEDURE' END AS kind,
       pg_get_function_identity_arguments(p.oid) AS arguments
  FROM pg_proc p
 WHERE p.pronamespace = 'cinema_pkg'::regnamespace
 ORDER BY kind, name;

--@@ 17 CINEMA | 3.4.3 Виклик підпрограм «пакета»
-- функції пакета в SQL-запиті
SELECT cinema_pkg.less_than_avg() AS less_avg, cinema_pkg.count_films(60) AS under_60,
       cinema_pkg.genre_studios('Комедія') AS comedy_studios;

-- процедури пакета
CALL cinema_pkg.insert_genre('Вестерн');
CALL cinema_pkg.ins_rental(3101, 3, 2);
CALL cinema_pkg.set_discount(p_film_id => 3, p_percent => 25);
CALL cinema_pkg.change_price(3, 9);
CALL cinema_pkg.list_films();
CALL cinema_pkg.fill_purchase();

SELECT genre_id, name, list_of_films FROM list_genre WHERE genre_id IN (1, 8) ORDER BY genre_id;
SELECT film_id, title, price, licenses, description FROM films WHERE film_id = 3;

-- перехоплення виключень пакета за кодом SQLSTATE
DO $$
BEGIN
  CALL cinema_pkg.ins_rental(3102, 10, 1);
EXCEPTION
  WHEN SQLSTATE 'E2030' THEN
    RAISE NOTICE 'Перехоплено e_no_licenses (SQLSTATE %): %', SQLSTATE, SQLERRM;
END;
$$;

DO $$
BEGIN
  CALL cinema_pkg.change_price(7, 40);
EXCEPTION
  WHEN SQLSTATE 'E2025' THEN
    RAISE NOTICE 'Перехоплено e_more_cut (SQLSTATE %): %', SQLSTATE, SQLERRM;
    RAISE NOTICE 'Мінімальна оптова кількість ліцензій: %', cinema_pkg.c_min_licenses();
END;
$$;

-- виключення, не оброблене на сервері, отримує клієнт
\set VERBOSITY verbose
CALL cinema_pkg.ins_rental(3103, 99);
