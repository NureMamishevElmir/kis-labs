--@@ 01 CINEMA | 3.3.1 Тригери каскадної зміни записів
-- тригерна функція: зміна ключа жанру переноситься в FILMS і EDITORS
CREATE OR REPLACE FUNCTION cascade_modify() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE films   SET genre_id = NEW.genre_id WHERE genre_id = OLD.genre_id;
  UPDATE editors SET genre_id = NEW.genre_id WHERE genre_id = OLD.genre_id;
  RETURN NULL;
END;
$$;

-- тригери події спрацьовують в алфавітному порядку імен: ім'я у верхньому регістрі
-- йде раніше за системні тригери перевірки зовнішніх ключів "RI_ConstraintTrigger_..."
CREATE TRIGGER "CASCADE_MODIFY"
AFTER UPDATE OF genre_id ON genres
FOR EACH ROW EXECUTE FUNCTION cascade_modify();

-- аналогічний тригер для FILMS: FILMS і RENTALS пов'язані за полем FILM_ID
CREATE OR REPLACE FUNCTION films_cascade_modify() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE rentals SET film_id = NEW.film_id WHERE film_id = OLD.film_id;
  RETURN NULL;
END;
$$;

CREATE TRIGGER "FILMS_CASCADE_MODIFY"
AFTER UPDATE OF film_id ON films
FOR EACH ROW EXECUTE FUNCTION films_cascade_modify();

-- тестові дані: жанр з фільмом, редактором і орендою
INSERT INTO genres  VALUES (50, 'Тестовий жанр', 'Для перевірки тригерів');
INSERT INTO editors VALUES (50, 'Тест Редактор', 'test@kino.ua', 50, NULL);
INSERT INTO films (film_id, genre_id, title, price, licenses, studio)
VALUES (50, 50, 'Тестовий фільм', 10, 5, 'Test Studio');
INSERT INTO rentals VALUES (nextval('rental_seq'), 5000, 50, LOCALTIMESTAMP(0), 1);

UPDATE genres SET genre_id = 51 WHERE genre_id = 50;
UPDATE films  SET film_id  = 51 WHERE film_id  = 50;

SELECT genre_id, name FROM genres WHERE genre_id >= 50;
SELECT film_id, genre_id, title FROM films WHERE film_id >= 50;
SELECT editor_id, full_name, genre_id FROM editors WHERE editor_id = 50;
SELECT rental_id, order_no, film_id FROM rentals WHERE order_no = 5000;

--@@ 02 CINEMA | 3.3.2 Тригери каскадного видалення записів
CREATE OR REPLACE FUNCTION films_cascade_delete() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM rentals WHERE film_id = OLD.film_id;
  RETURN OLD;              -- BEFORE-тригер має повернути рядок, інакше операцію буде скасовано
END;
$$;

CREATE TRIGGER films_cascade_delete
BEFORE DELETE ON films
FOR EACH ROW EXECUTE FUNCTION films_cascade_delete();

CREATE OR REPLACE FUNCTION cascade_delete() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM films   WHERE genre_id = OLD.genre_id;
  DELETE FROM editors WHERE genre_id = OLD.genre_id;
  RETURN OLD;
END;
$$;

CREATE TRIGGER cascade_delete
BEFORE DELETE ON genres
FOR EACH ROW EXECUTE FUNCTION cascade_delete();

-- видалення жанру видаляє його фільми, а через тригер FILMS – і їх оренди
DELETE FROM genres WHERE genre_id = 51;

SELECT COUNT(*) AS genres_51  FROM genres  WHERE genre_id = 51;
SELECT COUNT(*) AS films_51   FROM films   WHERE film_id  = 51;
SELECT COUNT(*) AS editors_50 FROM editors WHERE editor_id = 50;
SELECT COUNT(*) AS rentals_5000 FROM rentals WHERE order_no = 5000;

--@@ 03 CINEMA | 3.3.3 Перегляд інформації про тригери
SELECT trigger_name, action_timing AS timing, event_manipulation AS event,
       action_orientation AS level, event_object_table AS table_name
  FROM information_schema.triggers
 ORDER BY table_name, trigger_name;

SELECT tgname AS trigger_name, tgrelid::regclass AS table_name, tgfoid::regproc AS function,
       CASE tgenabled WHEN 'D' THEN 'DISABLED' ELSE 'ENABLED' END AS status
  FROM pg_trigger
 WHERE tgname = 'CASCADE_MODIFY';

SELECT pg_get_functiondef('cascade_delete'::regproc) AS trigger_body;

--@@ 04 CINEMA | 3.3.4.1 Тригер рівня команди для аудиту таблиці RENTALS
CREATE TABLE audit_pi (
  command_id NUMERIC(6) PRIMARY KEY,
  table_name VARCHAR(20),
  date_      VARCHAR(20),
  command    VARCHAR(6)
);

CREATE SEQUENCE pi1_seq;

CREATE OR REPLACE FUNCTION audit_rentals_stmt() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
  -- TG_OP містить вид команди: 'INSERT', 'UPDATE' або 'DELETE'
  INSERT INTO audit_pi VALUES (nextval('pi1_seq'), 'RENTALS',
                               TO_CHAR(LOCALTIMESTAMP, 'DD.MM.YYYY HH24:MI:SS'), TG_OP);
  RETURN NULL;
END;
$$;

CREATE TRIGGER audit_rentals_stmt
AFTER INSERT OR UPDATE OR DELETE ON rentals
FOR EACH STATEMENT EXECUTE FUNCTION audit_rentals_stmt();

--@@ 05 CINEMA | 3.3.4.2 Тригер рядка для аудиту команд UPDATE
CREATE TABLE audit_update_pi (
  id         NUMERIC(6) PRIMARY KEY,
  command_id NUMERIC(6) REFERENCES audit_pi (command_id),
  field_name VARCHAR(20),
  old_       VARCHAR(40),
  new_       VARCHAR(40)
);

CREATE SEQUENCE pi2_seq;

-- допоміжна функція (у PL/pgSQL немає локальних підпрограм)
CREATE OR REPLACE FUNCTION audit_log_field(p_field VARCHAR, p_old TEXT, p_new TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
  IF p_old IS DISTINCT FROM p_new THEN
    -- command_id заповнить тригер рівня команди, який спрацьовує після всіх тригерів рядка
    INSERT INTO audit_update_pi VALUES (nextval('pi2_seq'), NULL, p_field, p_old, p_new);
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION audit_rentals_row() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM audit_log_field('ORDER_NO',  OLD.order_no::TEXT,  NEW.order_no::TEXT);
  PERFORM audit_log_field('FILM_ID',   OLD.film_id::TEXT,   NEW.film_id::TEXT);
  PERFORM audit_log_field('RENT_DATE', OLD.rent_date::TEXT, NEW.rent_date::TEXT);
  PERFORM audit_log_field('QUANTITY',  OLD.quantity::TEXT,  NEW.quantity::TEXT);
  RETURN NULL;
END;
$$;

CREATE TRIGGER audit_rentals_row
AFTER UPDATE ON rentals
FOR EACH ROW EXECUTE FUNCTION audit_rentals_row();

-- функцію тригера рівня команди доповнено: прив'язує записи про змінені поля до своєї команди
CREATE OR REPLACE FUNCTION audit_rentals_stmt() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
  v_cmd_id audit_pi.command_id%TYPE := nextval('pi1_seq');
BEGIN
  INSERT INTO audit_pi VALUES (v_cmd_id, 'RENTALS',
                               TO_CHAR(LOCALTIMESTAMP, 'DD.MM.YYYY HH24:MI:SS'), TG_OP);
  IF TG_OP = 'UPDATE' THEN
    UPDATE audit_update_pi SET command_id = v_cmd_id WHERE command_id IS NULL;
  END IF;
  RETURN NULL;
END;
$$;

-- перевірка аудиту: вставка, оновлення двох рядків однією командою, оновлення двох полів, видалення
INSERT INTO rentals VALUES (nextval('rental_seq'), 5001, 1, LOCALTIMESTAMP(0), 2);
INSERT INTO rentals VALUES (nextval('rental_seq'), 5001, 2, LOCALTIMESTAMP(0), 3);
UPDATE rentals SET quantity = quantity + 1 WHERE order_no = 5001;
UPDATE rentals SET film_id = 3, order_no = 5002 WHERE order_no = 5001 AND film_id = 2;
DELETE FROM rentals WHERE order_no IN (5001, 5002);

SELECT * FROM audit_pi ORDER BY command_id;
SELECT * FROM audit_update_pi ORDER BY id;

--@@ 06 CINEMA | 3.3.5 Тригер перевірки робочого часу
-- межі робочого часу – змінні сесії work_rules.* (аналог змінних пакета), за замовчуванням 8 і 18
CREATE SCHEMA work_rules;
CREATE FUNCTION work_rules.start_hour() RETURNS INTEGER STABLE LANGUAGE sql
  AS $$SELECT COALESCE(NULLIF(current_setting('work_rules.start_hour', TRUE), ''), '8')::INTEGER$$;
CREATE FUNCTION work_rules.end_hour() RETURNS INTEGER STABLE LANGUAGE sql
  AS $$SELECT COALESCE(NULLIF(current_setting('work_rules.end_hour', TRUE), ''), '18')::INTEGER$$;
-- момент перевірки: поточний час або значення змінної сесії work_rules.check_time
CREATE FUNCTION work_rules.check_time() RETURNS TIMESTAMP STABLE LANGUAGE sql
  AS $$SELECT COALESCE(NULLIF(current_setting('work_rules.check_time', TRUE), '')::TIMESTAMP, LOCALTIMESTAMP)$$;

CREATE OR REPLACE FUNCTION films_work() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
  -- перевірити на вихідні: ISODOW 6 – субота, 7 – неділя
  IF EXTRACT(ISODOW FROM work_rules.check_time()) IN (6, 7) THEN
    RAISE EXCEPTION 'Не можна змінювати каталог фільмів у вихідні' USING ERRCODE = 'E2324';
  END IF;
  -- перевірити на робочі години
  IF EXTRACT(HOUR FROM work_rules.check_time()) < work_rules.start_hour()
     OR EXTRACT(HOUR FROM work_rules.check_time()) >= work_rules.end_hour() THEN
    RAISE EXCEPTION 'Не можна змінювати каталог фільмів у неробочий час' USING ERRCODE = 'E2326';
  END IF;
  RETURN NULL;
END;
$$;

CREATE TRIGGER films_work
BEFORE INSERT OR DELETE OR UPDATE ON films
FOR EACH STATEMENT EXECUTE FUNCTION films_work();

SELECT TO_CHAR(LOCALTIMESTAMP, 'Dy DD.MM.YYYY HH24:MI') AS now;

-- робочий час: зміна дозволена
UPDATE films SET price = price WHERE film_id = 1;

-- імітація неробочого часу: робочий день закінчується о 10:00
SELECT set_config('work_rules.end_hour', '10', FALSE) AS end_hour;
UPDATE films SET price = price WHERE film_id = 1;
DELETE FROM films WHERE film_id = 1;

SELECT set_config('work_rules.end_hour', '18', FALSE) AS end_hour;

-- імітація вихідного дня: перевірка для суботи 05.12.2026 12:00
SELECT set_config('work_rules.check_time', '2026-12-05 12:00', FALSE) AS check_time,
       TO_CHAR('2026-12-05'::DATE, 'Dy') AS day;
UPDATE films SET price = price WHERE film_id = 1;
SELECT set_config('work_rules.check_time', '', FALSE) AS check_time;


--@@ 07 CINEMA | 3.4 (варіант 1) Тригер «у жанрі має залишатися фільм»
-- тригер рівня команди з таблицями переходу: OLD TABLE / NEW TABLE містять усі змінені рядки,
-- перевірка виконується один раз після всієї команди
CREATE OR REPLACE FUNCTION keep_last_film() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
  g RECORD;
BEGIN
  -- зміни, які виконують каскадні тригери таблиці GENRES (вкладений рівень тригерів), не перевіряються:
  -- жанр змінюється або видаляється разом з усіма своїми фільмами
  IF pg_trigger_depth() > 1 THEN
    RETURN NULL;
  END IF;
  IF TG_OP = 'UPDATE' THEN
    -- обнулення ліцензій
    FOR g IN SELECT DISTINCT gn.genre_id, gn.name
               FROM new_rows n JOIN old_rows o ON o.film_id = n.film_id
               JOIN genres gn ON gn.genre_id = n.genre_id
              WHERE n.licenses = 0 AND o.licenses > 0 LOOP
      IF NOT EXISTS (SELECT 1 FROM films WHERE genre_id = g.genre_id AND licenses > 0) THEN
        RAISE EXCEPTION 'У жанрі «%» не залишиться жодного фільму з ліцензіями', g.name
          USING ERRCODE = 'E2041';
      END IF;
    END LOOP;
    -- перенесення фільму в інший жанр
    FOR g IN SELECT DISTINCT gn.genre_id, gn.name
               FROM old_rows o JOIN new_rows n ON n.film_id = o.film_id
               JOIN genres gn ON gn.genre_id = o.genre_id
              WHERE n.genre_id <> o.genre_id LOOP
      IF NOT EXISTS (SELECT 1 FROM films WHERE genre_id = g.genre_id) THEN
        RAISE EXCEPTION 'Не можна перенести останній фільм жанру «%» в інший жанр', g.name
          USING ERRCODE = 'E2043';
      END IF;
    END LOOP;
  ELSE
    FOR g IN SELECT DISTINCT gn.genre_id, gn.name
               FROM old_rows o JOIN genres gn ON gn.genre_id = o.genre_id LOOP
      IF NOT EXISTS (SELECT 1 FROM films WHERE genre_id = g.genre_id) THEN
        RAISE EXCEPTION 'Не можна видалити останній фільм жанру «%»', g.name
          USING ERRCODE = 'E2042';
      END IF;
    END LOOP;
  END IF;
  RETURN NULL;
END;
$$;

CREATE TRIGGER keep_last_film_upd
AFTER UPDATE ON films
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION keep_last_film();

CREATE TRIGGER keep_last_film_del
AFTER DELETE ON films
REFERENCING OLD TABLE AS old_rows
FOR EACH STATEMENT EXECUTE FUNCTION keep_last_film();

SELECT g.name AS genre, f.film_id, f.title, f.licenses
  FROM films f JOIN genres g ON g.genre_id = f.genre_id
 WHERE g.genre_id IN (4, 5) ORDER BY g.genre_id, f.film_id;

-- 1) єдиний фільм жанру «Документальний»: обнулити ліцензії не можна
UPDATE films SET licenses = 0 WHERE film_id = 11;
-- 2) у жанрі «Анімація» залишається «Коко»: обнулити ліцензії «Тачок» можна
BEGIN;
UPDATE films SET licenses = 0 WHERE film_id = 13;
-- 3) обнулення всіх фільмів жанру однією командою – заборонено
UPDATE films SET licenses = 0 WHERE genre_id = 5;
ROLLBACK;
-- 4) видалити останній фільм жанру не можна
DELETE FROM films WHERE film_id = 11;
-- 5) перенести останній фільм жанру в інший жанр не можна
UPDATE films SET genre_id = 1 WHERE film_id = 11;
-- 6) видалити фільм, якщо в жанрі є інші, можна
INSERT INTO films (film_id, genre_id, title, price, licenses, studio)
VALUES (60, 4, 'Планета Земля', 50, 10, 'BBC Earth');
DELETE FROM films WHERE film_id = 60;
-- 7) правило діє і для процедур пакета: оренда всіх ліцензій єдиного фільму жанру
CALL cinema_pkg.ins_rental(5100, 11, 25);
-- 8) каскадне видалення всього жанру разом з фільмами дозволене
INSERT INTO genres VALUES (52, 'Тимчасовий', NULL);
INSERT INTO films (film_id, genre_id, title, price, licenses, studio)
VALUES (61, 52, 'Тимчасовий фільм', 10, 1, 'Test Studio');
DELETE FROM genres WHERE genre_id = 52;

SELECT g.name AS genre, f.film_id, f.title, f.licenses
  FROM films f JOIN genres g ON g.genre_id = f.genre_id
 WHERE g.genre_id IN (4, 5) ORDER BY g.genre_id, f.film_id;
SELECT COUNT(*) AS films_60_61 FROM films WHERE film_id IN (60, 61);

--@@ 08 POSTGRES | Тригери подій бази даних
-- тригери подій створює суперкористувач; функції виконуються з правами власника (SECURITY DEFINER)
CREATE TABLE ddl_log (
  log_id    SERIAL PRIMARY KEY,
  event     TEXT,
  command   TEXT,
  object    TEXT,
  user_name TEXT,
  log_time  TIMESTAMP(0) DEFAULT LOCALTIMESTAMP(0)
);
GRANT SELECT ON ddl_log TO cinema;

-- журнал DDL-команд: тригер на подію ddl_command_end
CREATE OR REPLACE FUNCTION log_ddl() RETURNS EVENT_TRIGGER
LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN SELECT * FROM pg_event_trigger_ddl_commands() LOOP
    INSERT INTO ddl_log (event, command, object, user_name)
    VALUES (TG_EVENT, r.command_tag, r.object_identity, session_user);
  END LOOP;
END;
$$;

CREATE EVENT TRIGGER log_ddl ON ddl_command_end EXECUTE FUNCTION log_ddl();

-- заборона видалення основних таблиць і журнал видалень: тригер на подію sql_drop
CREATE OR REPLACE FUNCTION forbid_drop_table() RETURNS EVENT_TRIGGER
LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN SELECT * FROM pg_event_trigger_dropped_objects()
            WHERE object_type = 'table' AND schema_name = 'public'
              AND object_name IN ('genres', 'editors', 'films', 'rentals') LOOP
    RAISE EXCEPTION 'Видаляти таблицю % заборонено', UPPER(r.object_name) USING ERRCODE = 'E2050';
  END LOOP;
  -- pg_event_trigger_ddl_commands() не повертає видалених об'єктів, тому DROP записуємо тут
  FOR r IN SELECT * FROM pg_event_trigger_dropped_objects() WHERE original LOOP
    INSERT INTO ddl_log (event, command, object, user_name)
    VALUES (TG_EVENT, TG_TAG, r.object_identity, session_user);
  END LOOP;
END;
$$;

CREATE EVENT TRIGGER forbid_drop_table ON sql_drop EXECUTE FUNCTION forbid_drop_table();

SELECT evtname AS event_trigger, evtevent AS event, evtfoid::regproc AS function
  FROM pg_event_trigger ORDER BY evtname;

--@@ 09 CINEMA | Перевірка тригерів подій
-- DDL-команди користувача cinema потрапляють у журнал
CREATE TABLE tmp_ddl (id INTEGER);
ALTER TABLE tmp_ddl ADD COLUMN note VARCHAR(20);
CREATE INDEX tmp_ddl_idx ON tmp_ddl (id);
DROP TABLE tmp_ddl;

-- видалити основну таблицю не можна: команду DROP скасовано
DROP TABLE rentals;
SELECT COUNT(*) AS rentals_rows FROM rentals;

SELECT log_id, event, command, object, user_name FROM ddl_log ORDER BY log_id;

--@@ 10 CINEMA | Підсумковий перелік тригерів
SELECT t.tgname AS trigger_name, t.tgrelid::regclass AS table_name,
       it.action_timing AS timing, STRING_AGG(it.event_manipulation, ' OR ') AS event,
       it.action_orientation AS level,
       CASE t.tgenabled WHEN 'D' THEN 'DISABLED' ELSE 'ENABLED' END AS status
  FROM pg_trigger t
  JOIN information_schema.triggers it ON it.trigger_name = t.tgname
 WHERE NOT t.tgisinternal
 GROUP BY 1, 2, 3, 5, 6
 ORDER BY 2, 1;

SELECT evtname AS event_trigger, evtevent AS event,
       CASE evtenabled WHEN 'D' THEN 'DISABLED' ELSE 'ENABLED' END AS status
  FROM pg_event_trigger ORDER BY evtname;
