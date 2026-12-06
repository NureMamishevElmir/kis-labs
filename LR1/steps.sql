--@@ 01 CINEMA | 1.3.1.1 Функція LESS_THAN_AVG
CREATE OR REPLACE FUNCTION less_than_avg()
RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
  row_count INTEGER;
BEGIN
  SELECT COUNT(*) INTO row_count FROM films
   WHERE price < (SELECT AVG(price) FROM films);
  RETURN row_count;
END;
$$;

SELECT less_than_avg() AS cheaper_than_avg;

-- перевірка: середня ціна та фільми, дешевші за неї
SELECT ROUND(AVG(price), 2) AS avg_price FROM films;
SELECT film_id, title, price FROM films
 WHERE price < (SELECT AVG(price) FROM films) ORDER BY price;

--@@ 02 CINEMA | 1.3.1.2 Функція COUNT_FILMS з параметром
CREATE OR REPLACE FUNCTION count_films(new_price films.price%TYPE)
RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
  temp_count films.licenses%TYPE;
BEGIN
  SELECT COUNT(*) INTO temp_count FROM films
   WHERE price < new_price;
  RETURN temp_count;
END;
$$;

SELECT count_films(50) AS under_50, count_films(80) AS under_80, count_films(1000) AS under_1000;

-- функцію можна викликати і з анонімного блоку PL/pgSQL
DO $$
BEGIN
  RAISE NOTICE 'Фільмів дешевших за 60 грн: %', count_films(60);
END;
$$;

--@@ 03 CINEMA | 1.3.2.1 Процедура INSERT_GENRE та послідовність GENRE_SEQ
SELECT MAX(genre_id) AS last_id FROM genres;

CREATE SEQUENCE genre_seq START WITH 6;

CREATE OR REPLACE PROCEDURE insert_genre(new_name VARCHAR,
                                         new_info VARCHAR DEFAULT 'Новий жанр')
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO genres VALUES (nextval('genre_seq'), new_name, new_info);
END;
$$;

CALL insert_genre('Жахи');
CALL insert_genre('Мюзикл', 'Фільми з піснями і танцями');

SELECT * FROM genres ORDER BY genre_id;

--@@ 04 CINEMA | 1.3.2.2 Процедура оренди INS_RENTAL (варіант з методички)
SELECT MAX(rental_id) AS last_id FROM rentals;

CREATE SEQUENCE rental_seq START WITH 13;

CREATE OR REPLACE PROCEDURE ins_rental(new_order     NUMERIC,
                                       new_film_id   NUMERIC,
                                       new_date      TIMESTAMP DEFAULT LOCALTIMESTAMP(0),
                                       need_quantity INTEGER   DEFAULT 1)
LANGUAGE plpgsql AS $$
DECLARE
  licenses1 INTEGER;
BEGIN
  SELECT licenses INTO licenses1 FROM films WHERE film_id = new_film_id;
  IF licenses1 < need_quantity THEN
    RAISE NOTICE 'Не вистачає % ліцензій фільму', need_quantity - licenses1;
  ELSIF licenses1 = need_quantity THEN
    DELETE FROM films WHERE film_id = new_film_id;
    INSERT INTO rentals VALUES (nextval('rental_seq'), new_order, new_film_id, new_date, need_quantity);
    COMMIT;
  ELSE
    UPDATE films SET licenses = licenses - need_quantity WHERE film_id = new_film_id;
    INSERT INTO rentals VALUES (nextval('rental_seq'), new_order, new_film_id, new_date, need_quantity);
    COMMIT;
  END IF;
END;
$$;

-- позиційна нотація
CALL ins_rental(2001, 4, LOCALTIMESTAMP(0), 5);
-- іменна нотація (порядок параметрів довільний)
CALL ins_rental(need_quantity => 3, new_film_id => 6, new_order => 2002);
-- змішана нотація, дата – за замовчуванням
CALL ins_rental(2003, 12, need_quantity => 2);
-- нестача ліцензій
CALL ins_rental(new_order => 2004, new_film_id => 11, need_quantity => 40);

SELECT film_id, title, licenses FROM films WHERE film_id IN (4, 6, 11, 12) ORDER BY film_id;
SELECT * FROM rentals WHERE rental_id >= 13 ORDER BY rental_id;

--@@ 05 CINEMA | Помилки процедури INS_RENTAL при оренді всіх ліцензій
-- фільм 10 має 20 ліцензій і вже має оренду в RENTALS
SELECT f.film_id, f.title, f.licenses,
       (SELECT COUNT(*) FROM rentals r WHERE r.film_id = f.film_id) AS rentals_cnt
  FROM films f WHERE f.film_id IN (9, 10) ORDER BY f.film_id;

CALL ins_rental(2005, 10, need_quantity => 20);

-- фільм 9 оренд ще не має: DELETE проходить, але INSERT посилається на вже видалений фільм
CALL ins_rental(2006, 9, need_quantity => 30);

-- до COMMIT процедура не дійшла: зміни обох невдалих викликів скасовано
SELECT film_id, title, licenses FROM films WHERE film_id IN (9, 10) ORDER BY film_id;

--@@ 06 CINEMA | Перероблена процедура INS_RENTAL
CREATE OR REPLACE PROCEDURE ins_rental(new_order     NUMERIC,
                                       new_film_id   NUMERIC,
                                       new_date      TIMESTAMP DEFAULT LOCALTIMESTAMP(0),
                                       need_quantity INTEGER   DEFAULT 1)
LANGUAGE plpgsql AS $$
DECLARE
  licenses1 INTEGER;
BEGIN
  BEGIN
    -- STRICT: якщо рядка немає, виникає виключення NO_DATA_FOUND
    SELECT licenses INTO STRICT licenses1 FROM films WHERE film_id = new_film_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE NOTICE 'Фільм з кодом % не знайдено', new_film_id;
      RETURN;
  END;
  IF licenses1 < need_quantity THEN
    RAISE NOTICE 'Не вистачає % ліцензій фільму', need_quantity - licenses1;
  ELSE
    -- фільм не видаляємо: на нього посилаються записи RENTALS (старі й нова оренда);
    -- якщо ліцензії закінчились, фільм лишається в каталозі з LICENSES = 0
    UPDATE films SET licenses = licenses - need_quantity WHERE film_id = new_film_id;
    INSERT INTO rentals VALUES (nextval('rental_seq'), new_order, new_film_id, new_date, need_quantity);
    COMMIT;
    IF licenses1 = need_quantity THEN
      RAISE NOTICE 'Орендовано всі ліцензії фільму %, фільм тимчасово недоступний', new_film_id;
    END IF;
  END IF;
END;
$$;

CALL ins_rental(2005, 10, need_quantity => 20);
CALL ins_rental(2006, 9, need_quantity => 30);
CALL ins_rental(2007, 99);

SELECT film_id, title, licenses FROM films WHERE film_id IN (9, 10) ORDER BY film_id;
SELECT * FROM rentals WHERE rental_id >= 13 ORDER BY rental_id;

--@@ 07 CINEMA | 1.4.1 (варіант 1) Процедура SET_DISCOUNT
CREATE OR REPLACE PROCEDURE set_discount(p_film_id films.film_id%TYPE,
                                         p_percent NUMERIC)
LANGUAGE plpgsql AS $$
DECLARE
  n INTEGER;
BEGIN
  UPDATE films
     SET description = 'Знижка ' || p_percent || ' %'
   WHERE film_id = p_film_id;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n = 0 THEN
    RAISE NOTICE 'Фільм з кодом % не знайдено', p_film_id;
  ELSE
    RAISE NOTICE 'Фільм %: записано знижку % %%', p_film_id, p_percent;
  END IF;
END;
$$;

SELECT film_id, title, description FROM films WHERE film_id IN (7, 13) ORDER BY film_id;

CALL set_discount(7, 15);
CALL set_discount(p_percent => 30, p_film_id => 13);
CALL set_discount(99, 10);

SELECT film_id, title, description FROM films WHERE film_id IN (7, 13) ORDER BY film_id;

--@@ 08 CINEMA | 1.4.2 (варіант 1) Функція GENRE_STUDIOS
-- результат – список (колекція) кіностудій заданого жанру: тип-масив
CREATE DOMAIN studio_list AS VARCHAR(20)[];

CREATE OR REPLACE FUNCTION genre_studios(p_genre genres.name%TYPE)
RETURNS studio_list
LANGUAGE plpgsql AS $$
DECLARE
  result studio_list;
BEGIN
  SELECT ARRAY_AGG(DISTINCT f.studio ORDER BY f.studio) INTO result
    FROM films f JOIN genres g ON g.genre_id = f.genre_id
   WHERE g.name = p_genre;
  RETURN COALESCE(result, '{}');
END;
$$;

-- виклик у SQL: масив можна вивести цілком або розгорнути функцією UNNEST()
SELECT genre_studios('Фантастика') AS studios;
SELECT UNNEST(genre_studios('Драма')) AS studio;

-- виклик у PL/pgSQL
DO $$
DECLARE
  s   studio_list;
  txt TEXT;
  g   RECORD;
BEGIN
  FOR g IN (SELECT name FROM genres ORDER BY genre_id) LOOP
    s := genre_studios(g.name);
    txt := RPAD(g.name, 16) || '(' || COALESCE(ARRAY_LENGTH(s, 1), 0) || '): ';
    FOR i IN 1 .. COALESCE(ARRAY_LENGTH(s, 1), 0) LOOP
      txt := txt || s[i] || CASE WHEN i < ARRAY_LENGTH(s, 1) THEN '; ' ELSE '' END;
    END LOOP;
    RAISE NOTICE '%', txt;
  END LOOP;
END;
$$;

--@@ 09 CINEMA | Створені підпрограми у словнику даних
SELECT p.proname AS object_name,
       CASE p.prokind WHEN 'f' THEN 'FUNCTION' WHEN 'p' THEN 'PROCEDURE' END AS object_type,
       pg_get_function_result(p.oid) AS returns
  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
 WHERE n.nspname = 'public'
 ORDER BY object_type, object_name;

SELECT sequence_name, start_value FROM information_schema.sequences ORDER BY 1;
SELECT domain_name, data_type FROM information_schema.domains WHERE domain_schema = 'public';

SELECT r.routine_name AS object_name, p.ordinal_position AS position,
       p.parameter_name AS argument_name, p.data_type, p.parameter_mode AS in_out,
       p.parameter_default AS default_value
  FROM information_schema.routines r
  JOIN information_schema.parameters p
    ON p.specific_schema = r.specific_schema AND p.specific_name = r.specific_name
 WHERE r.routine_name IN ('ins_rental', 'set_discount', 'genre_studios')
 ORDER BY 1, 2;
