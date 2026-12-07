--
-- PostgreSQL database dump
--

\restrict WhMOex43r1cwycZqjD01XvzMWXQbQh5e9kKmEFiWORTogJ3VkVhE0doFxpxPnpT

-- Dumped from database version 18.6 (Debian 18.6-1.pgdg13+2)
-- Dumped by pg_dump version 18.6 (Debian 18.6-1.pgdg13+2)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: cinema_pkg; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA cinema_pkg;


--
-- Name: SCHEMA cinema_pkg; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA cinema_pkg IS 'Підпрограми онлайн-кінотеатру (аналог пакета CINEMA_PKG)';


--
-- Name: rent_data; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA rent_data;


--
-- Name: studio_list; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.studio_list AS character varying(20)[];


--
-- Name: c_min_licenses(); Type: FUNCTION; Schema: cinema_pkg; Owner: -
--

CREATE FUNCTION cinema_pkg.c_min_licenses() RETURNS integer
    LANGUAGE sql IMMUTABLE
    AS $$SELECT 10$$;


--
-- Name: change_price(numeric, numeric); Type: PROCEDURE; Schema: cinema_pkg; Owner: -
--

CREATE PROCEDURE cinema_pkg.change_price(IN p_film_id numeric, IN p_delta numeric)
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: count_films(numeric); Type: FUNCTION; Schema: cinema_pkg; Owner: -
--

CREATE FUNCTION cinema_pkg.count_films(p_price numeric) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
  n INTEGER;
BEGIN
  SELECT COUNT(*) INTO n FROM films WHERE price < p_price;
  RETURN n;
END;
$$;


--
-- Name: fill_purchase(); Type: PROCEDURE; Schema: cinema_pkg; Owner: -
--

CREATE PROCEDURE cinema_pkg.fill_purchase()
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: genre_studios(character varying); Type: FUNCTION; Schema: cinema_pkg; Owner: -
--

CREATE FUNCTION cinema_pkg.genre_studios(p_genre character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: ins_rental(numeric, numeric, integer, timestamp without time zone); Type: PROCEDURE; Schema: cinema_pkg; Owner: -
--

CREATE PROCEDURE cinema_pkg.ins_rental(IN p_order numeric, IN p_film_id numeric, IN p_quantity integer DEFAULT 1, IN p_date timestamp without time zone DEFAULT LOCALTIMESTAMP(0))
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: insert_genre(character varying, character varying); Type: PROCEDURE; Schema: cinema_pkg; Owner: -
--

CREATE PROCEDURE cinema_pkg.insert_genre(IN p_name character varying, IN p_info character varying DEFAULT 'Новий жанр'::character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO genres VALUES (nextval('genre_seq'), p_name, p_info);
END;
$$;


--
-- Name: less_than_avg(); Type: FUNCTION; Schema: cinema_pkg; Owner: -
--

CREATE FUNCTION cinema_pkg.less_than_avg() RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
  n INTEGER;
BEGIN
  SELECT COUNT(*) INTO n FROM films WHERE price < (SELECT AVG(price) FROM films);
  RETURN n;
END;
$$;


--
-- Name: list_films(); Type: PROCEDURE; Schema: cinema_pkg; Owner: -
--

CREATE PROCEDURE cinema_pkg.list_films()
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: raise_exc(character varying, text); Type: FUNCTION; Schema: cinema_pkg; Owner: -
--

CREATE FUNCTION cinema_pkg.raise_exc(p_name character varying, p_message text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  e cinema_pkg.exceptions%ROWTYPE;
BEGIN
  SELECT * INTO STRICT e FROM cinema_pkg.exceptions WHERE name = p_name;
  RAISE EXCEPTION '%', COALESCE(p_message, e.message) USING ERRCODE = e.sqlstate;
END;
$$;


--
-- Name: set_discount(numeric, numeric); Type: PROCEDURE; Schema: cinema_pkg; Owner: -
--

CREATE PROCEDURE cinema_pkg.set_discount(IN p_film_id numeric, IN p_percent numeric)
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: add_film(character varying, numeric, numeric, character varying, numeric, character varying); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.add_film(IN title1 character varying, IN price1 numeric, IN licenses1 numeric, IN studio1 character varying, IN genre_id1 numeric, IN description1 character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: buy_licenses(numeric, numeric); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.buy_licenses(IN film_id1 numeric, IN quantity1 numeric)
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: change_price(numeric, numeric); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.change_price(IN p_film_id numeric, IN p_delta numeric)
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: count_films(numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.count_films(new_price numeric) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
  temp_count films.licenses%TYPE;
BEGIN
  SELECT COUNT(*) INTO temp_count FROM films
   WHERE price < new_price;
  RETURN temp_count;
END;
$$;


--
-- Name: discount(character varying, numeric); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.discount(IN g_name character varying, IN price1 numeric)
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: fill_purchase(); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.fill_purchase()
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: genre_studios(character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.genre_studios(p_genre character varying) RETURNS public.studio_list
    LANGUAGE plpgsql
    AS $$
DECLARE
  result studio_list;
BEGIN
  SELECT ARRAY_AGG(DISTINCT f.studio ORDER BY f.studio) INTO result
    FROM films f JOIN genres g ON g.genre_id = f.genre_id
   WHERE g.name = p_genre;
  RETURN COALESCE(result, '{}');
END;
$$;


--
-- Name: genre_studios_str(character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.genre_studios_str(p_genre character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: ins_rental(numeric, numeric, timestamp without time zone, integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.ins_rental(IN new_order numeric, IN new_film_id numeric, IN new_date timestamp without time zone DEFAULT LOCALTIMESTAMP(0), IN need_quantity integer DEFAULT 1)
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: insert_genre(character varying, character varying); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.insert_genre(IN new_name character varying, IN new_info character varying DEFAULT 'Новий жанр'::character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO genres VALUES (nextval('genre_seq'), new_name, new_info);
END;
$$;


--
-- Name: less_than_avg(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.less_than_avg() RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
  row_count INTEGER;
BEGIN
  SELECT COUNT(*) INTO row_count FROM films
   WHERE price < (SELECT AVG(price) FROM films);
  RETURN row_count;
END;
$$;


--
-- Name: list_films(); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.list_films()
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: list_films2(); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.list_films2()
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: set_discount(numeric, numeric); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.set_discount(IN p_film_id numeric, IN p_percent numeric)
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: max_price(); Type: FUNCTION; Schema: rent_data; Owner: -
--

CREATE FUNCTION rent_data.max_price() RETURNS real
    LANGUAGE sql STABLE
    AS $$SELECT COALESCE(NULLIF(current_setting('rent_data.max_price', TRUE), ''), '150.00')::REAL$$;


--
-- Name: min_licenses(); Type: FUNCTION; Schema: rent_data; Owner: -
--

CREATE FUNCTION rent_data.min_licenses() RETURNS integer
    LANGUAGE sql IMMUTABLE
    AS $$SELECT 10$$;


--
-- Name: not_type_storage(); Type: FUNCTION; Schema: rent_data; Owner: -
--

CREATE FUNCTION rent_data.not_type_storage() RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $$SELECT 'E0013'$$;


--
-- Name: set_max_price(real); Type: FUNCTION; Schema: rent_data; Owner: -
--

CREATE FUNCTION rent_data.set_max_price(p real) RETURNS void
    LANGUAGE sql
    AS $$SELECT set_config('rent_data.max_price', p::TEXT, FALSE)$$;


--
-- Name: work_host(); Type: FUNCTION; Schema: rent_data; Owner: -
--

CREATE FUNCTION rent_data.work_host() RETURNS inet
    LANGUAGE sql IMMUTABLE
    AS $$SELECT '127.0.0.1'::INET$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: exceptions; Type: TABLE; Schema: cinema_pkg; Owner: -
--

CREATE TABLE cinema_pkg.exceptions (
    name character varying(20) NOT NULL,
    sqlstate character(5) NOT NULL,
    message character varying(60)
);


--
-- Name: audit_pi_exc; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_pi_exc (
    num_pp numeric(5,0) NOT NULL,
    user_name character varying(20),
    date_in character varying(25),
    table_name character varying(20),
    terminal character varying(30)
);


--
-- Name: buy_cur; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.buy_cur
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: editors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.editors (
    editor_id numeric(5,0) NOT NULL,
    full_name character varying(30) NOT NULL,
    email character varying(40),
    genre_id numeric(4,0) NOT NULL,
    information character varying(40),
    CONSTRAINT editors_email_ck CHECK (((email)::text ~~ '%_@_%'::text))
);


--
-- Name: film_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.film_seq
    START WITH 14
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: films; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.films (
    film_id numeric(4,0) NOT NULL,
    genre_id numeric(4,0) NOT NULL,
    title character varying(30) NOT NULL,
    price numeric(10,2),
    licenses integer DEFAULT 1,
    studio character varying(20),
    description character varying(50),
    extra_info jsonb,
    CONSTRAINT films_lic_ck CHECK ((licenses >= 0)),
    CONSTRAINT films_price_ck CHECK ((price >= (0)::numeric))
);


--
-- Name: genre_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.genre_seq
    START WITH 6
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: genres; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.genres (
    genre_id numeric(4,0) NOT NULL,
    name character varying(20) NOT NULL,
    info character varying(40) DEFAULT NULL::character varying
);


--
-- Name: list_genre; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.list_genre (
    genre_id numeric(4,0) NOT NULL,
    name character varying(20),
    list_of_films character varying(2000)
);


--
-- Name: opt_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.opt_audit (
    opt_id numeric(3,0) NOT NULL,
    film_id numeric(5,0) NOT NULL,
    info character varying(20)
);


--
-- Name: opt_cur; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.opt_cur
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: order_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.order_seq
    START WITH 3000
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pi_exc; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pi_exc
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: purchase; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase (
    studio character varying(20),
    title character varying(30),
    price numeric(10,2),
    amount integer
);


--
-- Name: rental_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rental_seq
    START WITH 13
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rentals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rentals (
    rental_id numeric(6,0) NOT NULL,
    order_no numeric(6,0),
    film_id numeric(4,0) NOT NULL,
    rent_date timestamp(0) without time zone DEFAULT LOCALTIMESTAMP(0) NOT NULL,
    quantity integer DEFAULT 1,
    CONSTRAINT rentals_qty_ck CHECK ((quantity > 0))
);


--
-- Name: result; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.result (
    name character varying(30),
    val numeric(10,2)
);


--
-- Name: retail_buy; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.retail_buy (
    buy_id numeric(5,0) NOT NULL,
    film_id numeric(5,0),
    quantity numeric(5,0),
    date_buy timestamp(0) without time zone,
    seller character varying(20)
);


--
-- Name: seq_genre; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.seq_genre
    START WITH 6
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: seq_rental; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.seq_rental
    START WITH 13
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Data for Name: exceptions; Type: TABLE DATA; Schema: cinema_pkg; Owner: -
--

COPY cinema_pkg.exceptions (name, sqlstate, message) FROM stdin;
e_no_film	E2020	Фільм не знайдено
e_negative	E2021	Негативна ціна
e_big_cut	E2022	Зниження ціни більше, ніж на 50%
e_rise	E2023	Подорожчання
e_no_need	E2024	Знижка не потрібна
e_more_cut	E2025	Збільшити знижку на 10%
e_no_licenses	E2030	Не вистачає ліцензій
e_bad_percent	E2031	Знижка має бути від 1 до 99 %
\.


--
-- Data for Name: audit_pi_exc; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.audit_pi_exc (num_pp, user_name, date_in, table_name, terminal) FROM stdin;
1	postgres	07:12:26:13:51:55	FILMS	127.0.0.1
2	cinema	07:12:26:13:51:56	FILMS	172.17.0.1
\.


--
-- Data for Name: editors; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.editors (editor_id, full_name, email, genre_id, information) FROM stdin;
1	Олена Коваленко	o.kovalenko@kino.ua	1	Головний редактор розділу
2	Андрій Шевчук	a.shevchuk@kino.ua	2	Куратор добірок sci-fi
3	Марія Бондар	m.bondar@kino.ua	3	\N
4	Ігор Мельник	i.melnyk@kino.ua	2	Модератор відгуків
\.


--
-- Data for Name: films; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.films (film_id, genre_id, title, price, licenses, studio, description, extra_info) FROM stdin;
1	1	Втеча з Шоушенка	79.00	50	Castle Rock	Історія надії за ґратами	{"tags": ["classic", "popular"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 142}, "year": 1994, "promo": {"until": "2026-12-31", "discount": 20}, "rating": {"age": "16+", "imdb": 9.3}, "director": "Френк Дарабонт", "languages": ["uk", "en"]}
8	3	Сам удома	39.00	70	20th Century	Різдвяні пригоди Кевіна	{"tags": ["family", "classic"], "tech": {"audio": "stereo", "quality": "HD", "duration_min": 103}, "year": 1990, "rating": {"age": "0+", "imdb": 7.7}, "director": "Кріс Коламбус", "languages": ["uk", "en"]}
11	4	Земля: один дивовижний день	55.00	25	BBC Earth	Один день з життя планети	{"tags": ["family", "nature"], "tech": {"audio": "5.1", "quality": "4K", "duration_min": 94}, "year": 2017, "rating": {"age": "0+", "imdb": 7.5}, "director": "Пітер Вебер", "languages": ["uk", "en"]}
6	2	Матриця	49.00	57	Warner Bros	Червона чи синя пігулка	{"tags": ["classic", "oscar"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 136}, "year": 1999, "rating": {"age": "16+", "imdb": 8.7}, "director": "Вачовскі", "languages": ["uk", "en"]}
10	3	Великий Лебовскі	45.00	0	Working Title	Чувак і вкрадений килим	{"tags": ["cult", "new"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 117}, "year": 1998, "rating": {"age": "18+", "imdb": 8.1}, "director": "Брати Коен", "languages": ["uk", "en"]}
9	3	Маска	39.00	0	New Line	Зелена маска змінює все	{"tech": {"audio": "stereo", "quality": "HD", "duration_min": 101}, "year": 1994, "rating": {"age": "12+", "imdb": 7.0}, "director": "Чак Рассел", "languages": ["en"]}
7	2	Дюна	119.00	120	Legendary	Знижка 15 %	{"tags": ["oscar", "imax"], "tech": {"audio": "Atmos", "quality": "4K", "duration_min": 155}, "year": 2021, "promo": {"until": "2026-12-15", "discount": 15}, "rating": {"age": "12+", "imdb": 8.0}, "director": "Дені Вільнев", "languages": ["uk", "en"]}
13	5	Тачки	49.00	40	Pixar	Знижка 30 %	{"tags": ["family"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 117}, "year": 2006, "rating": {"age": "0+", "imdb": 7.3}, "director": "Джон Лассетер", "languages": ["uk", "en"]}
5	2	Початок	89.00	80	Warner Bros	Знижка 20 %	{"tags": ["oscar", "popular"], "tech": {"audio": "5.1", "quality": "4K", "duration_min": 148}, "year": 2010, "rating": {"age": "16+", "imdb": 8.8}, "director": "Крістофер Нолан", "languages": ["uk", "en"]}
12	5	Коко	75.00	88	Pixar	Знижка 10 %	{"tags": ["oscar", "family"], "tech": {"audio": "Atmos", "quality": "4K", "duration_min": 105}, "year": 2017, "rating": {"age": "6+", "imdb": 8.4}, "director": "Лі Анкрич", "languages": ["uk", "en", "es"]}
14	2	Аватар	109.00	60	20th Century	Світ Пандори	\N
4	2	Інтерстеллар	79.00	75	Warner Bros	Подорож крізь червоточину	{"tags": ["oscar", "popular", "imax"], "tech": {"audio": "Atmos", "quality": "4K", "duration_min": 169}, "year": 2014, "rating": {"age": "12+", "imdb": 8.7}, "director": "Крістофер Нолан", "languages": ["uk", "en"]}
2	1	Зелена миля	59.00	40	Castle Rock	Наглядач і незвичайний в'язень	{"tags": ["classic", "popular"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 189}, "year": 1999, "rating": {"age": "16+", "imdb": 8.6}, "director": "Френк Дарабонт", "languages": ["uk", "en"]}
3	1	Форрест Гамп	50.00	28	Paramount	Знижка 25 %	{"tags": ["oscar", "classic"], "tech": {"audio": "5.1", "quality": "4K", "duration_min": 142}, "year": 1994, "rating": {"age": "12+", "imdb": 8.8}, "director": "Роберт Земекіс", "languages": ["uk", "en", "pl"]}
\.


--
-- Data for Name: genres; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.genres (genre_id, name, info) FROM stdin;
1	Драма	Глибокі історії про людей
2	Фантастика	Наукова фантастика та фентезі
3	Комедія	\N
4	Документальний	Науково-популярне кіно
5	Анімація	Мультфільми для всієї родини
6	Жахи	Новий жанр
7	Мюзикл	Фільми з піснями і танцями
8	Вестерн	Новий жанр
\.


--
-- Data for Name: list_genre; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.list_genre (genre_id, name, list_of_films) FROM stdin;
1	Драма	Втеча з Шоушенка/79.00/50; Зелена миля/59.00/40; Форрест Гамп/50.00/28; 
2	Фантастика	Аватар/109.00/60; Дюна/119.00/120; Інтерстеллар/79.00/75; Матриця/49.00/57; Початок/89.00/80; 
3	Комедія	Великий Лебовскі/45.00/0; Маска/39.00/0; Сам удома/39.00/70; 
4	Документальний	Земля: один дивовижний день/55.00/25; 
5	Анімація	Коко/75.00/88; Тачки/49.00/40; 
6	Жахи	(немає фільмів)
7	Мюзикл	(немає фільмів)
8	Вестерн	(немає фільмів)
\.


--
-- Data for Name: opt_audit; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.opt_audit (opt_id, film_id, info) FROM stdin;
1	99	Немає такого фільму
\.


--
-- Data for Name: purchase; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.purchase (studio, title, price, amount) FROM stdin;
Castle Rock	Втеча з Шоушенка	79.00	20
20th Century	Сам удома	39.00	30
BBC Earth	Земля: один дивовижний день	55.00	20
Warner Bros	Матриця	49.00	30
Working Title	Великий Лебовскі	45.00	30
New Line	Маска	39.00	30
Legendary	Дюна	119.00	10
Pixar	Тачки	49.00	30
Warner Bros	Початок	89.00	20
Pixar	Коко	75.00	20
20th Century	Аватар	109.00	10
Warner Bros	Інтерстеллар	79.00	20
Castle Rock	Зелена миля	59.00	20
Paramount	Форрест Гамп	50.00	30
\.


--
-- Data for Name: rentals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.rentals (rental_id, order_no, film_id, rent_date, quantity) FROM stdin;
1	1001	4	2026-11-20 16:43:19	2
2	1001	7	2026-11-20 16:43:19	1
3	1002	1	2026-11-21 16:43:19	1
4	1002	3	2026-11-21 16:43:19	1
5	1003	5	2026-11-22 16:43:19	3
6	1003	6	2026-11-22 16:43:19	1
7	1004	2	2026-11-23 14:43:19	1
8	1004	8	2026-11-23 14:43:19	2
9	1005	4	2026-11-23 16:13:19	1
10	1005	10	2026-11-23 16:13:19	1
11	1006	12	2026-11-23 16:33:19	2
12	1006	7	2026-11-23 16:33:19	1
13	2001	4	2026-11-23 16:43:21	5
14	2002	6	2026-11-23 16:43:21	3
15	2003	12	2026-11-23 16:43:21	2
17	2005	10	2026-11-23 16:43:22	20
18	2006	9	2026-11-23 16:43:22	30
19	3000	4	2026-12-07 13:51:58	20
20	3101	3	2026-12-07 13:51:59	2
\.


--
-- Data for Name: result; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.result (name, val) FROM stdin;
Початок	7120.00
Інтерстеллар	9405.00
Коко	6600.00
Дюна	14280.00
\.


--
-- Data for Name: retail_buy; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.retail_buy (buy_id, film_id, quantity, date_buy, seller) FROM stdin;
1	5	3	2026-12-07 13:51:58	cinema
\.


--
-- Name: buy_cur; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.buy_cur', 1, true);


--
-- Name: film_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.film_seq', 14, true);


--
-- Name: genre_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.genre_seq', 8, true);


--
-- Name: opt_cur; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.opt_cur', 1, true);


--
-- Name: order_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.order_seq', 3000, true);


--
-- Name: pi_exc; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.pi_exc', 2, true);


--
-- Name: rental_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rental_seq', 20, true);


--
-- Name: seq_genre; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.seq_genre', 6, false);


--
-- Name: seq_rental; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.seq_rental', 13, false);


--
-- Name: exceptions exceptions_pkey; Type: CONSTRAINT; Schema: cinema_pkg; Owner: -
--

ALTER TABLE ONLY cinema_pkg.exceptions
    ADD CONSTRAINT exceptions_pkey PRIMARY KEY (name);


--
-- Name: exceptions exceptions_sqlstate_key; Type: CONSTRAINT; Schema: cinema_pkg; Owner: -
--

ALTER TABLE ONLY cinema_pkg.exceptions
    ADD CONSTRAINT exceptions_sqlstate_key UNIQUE (sqlstate);


--
-- Name: audit_pi_exc audit_pi_exc_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_pi_exc
    ADD CONSTRAINT audit_pi_exc_pkey PRIMARY KEY (num_pp);


--
-- Name: editors editors_email_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.editors
    ADD CONSTRAINT editors_email_uk UNIQUE (email);


--
-- Name: editors editors_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.editors
    ADD CONSTRAINT editors_pk PRIMARY KEY (editor_id);


--
-- Name: films films_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.films
    ADD CONSTRAINT films_pk PRIMARY KEY (film_id);


--
-- Name: genres genres_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.genres
    ADD CONSTRAINT genres_pk PRIMARY KEY (genre_id);


--
-- Name: list_genre list_genre_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.list_genre
    ADD CONSTRAINT list_genre_pkey PRIMARY KEY (genre_id);


--
-- Name: opt_audit opt_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opt_audit
    ADD CONSTRAINT opt_audit_pkey PRIMARY KEY (opt_id);


--
-- Name: rentals rentals_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rentals
    ADD CONSTRAINT rentals_pk PRIMARY KEY (rental_id);


--
-- Name: retail_buy retail_buy_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.retail_buy
    ADD CONSTRAINT retail_buy_pkey PRIMARY KEY (buy_id);


--
-- Name: name_genre_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX name_genre_idx ON public.genres USING btree (name);


--
-- Name: rentals_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX rentals_date_idx ON public.rentals USING btree (rent_date);


--
-- Name: editors editors_genre_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.editors
    ADD CONSTRAINT editors_genre_fk FOREIGN KEY (genre_id) REFERENCES public.genres(genre_id);


--
-- Name: films films_genre_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.films
    ADD CONSTRAINT films_genre_fk FOREIGN KEY (genre_id) REFERENCES public.genres(genre_id);


--
-- Name: rentals rentals_film_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rentals
    ADD CONSTRAINT rentals_film_fk FOREIGN KEY (film_id) REFERENCES public.films(film_id);


--
-- PostgreSQL database dump complete
--

\unrestrict WhMOex43r1cwycZqjD01XvzMWXQbQh5e9kKmEFiWORTogJ3VkVhE0doFxpxPnpT

