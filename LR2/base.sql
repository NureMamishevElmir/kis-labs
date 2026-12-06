--
-- PostgreSQL database dump
--

\restrict Aihq18KIjw7iy2LZTGZ6kBo6f3XibseiNDZk1AIihSwGXMZJ1wSdSgHK5LVBejh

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
-- Name: studio_list; Type: DOMAIN; Schema: public; Owner: -
--

CREATE DOMAIN public.studio_list AS character varying(20)[];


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
-- Name: set_discount(numeric, numeric); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.set_discount(IN p_film_id numeric, IN p_percent numeric)
    LANGUAGE plpgsql
    AS $$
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


SET default_tablespace = '';

SET default_table_access_method = heap;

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
2	1	Зелена миля	69.00	40	Castle Rock	Наглядач і незвичайний в'язень	{"tags": ["classic", "popular"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 189}, "year": 1999, "rating": {"age": "16+", "imdb": 8.6}, "director": "Френк Дарабонт", "languages": ["uk", "en"]}
3	1	Форрест Гамп	59.00	30	Paramount	Життя як коробка цукерок	{"tags": ["oscar", "classic"], "tech": {"audio": "5.1", "quality": "4K", "duration_min": 142}, "year": 1994, "rating": {"age": "12+", "imdb": 8.8}, "director": "Роберт Земекіс", "languages": ["uk", "en", "pl"]}
5	2	Початок	89.00	80	Warner Bros	Крадіжка ідей уві сні	{"tags": ["oscar", "popular"], "tech": {"audio": "5.1", "quality": "4K", "duration_min": 148}, "year": 2010, "rating": {"age": "16+", "imdb": 8.8}, "director": "Крістофер Нолан", "languages": ["uk", "en"]}
8	3	Сам удома	39.00	70	20th Century	Різдвяні пригоди Кевіна	{"tags": ["family", "classic"], "tech": {"audio": "stereo", "quality": "HD", "duration_min": 103}, "year": 1990, "rating": {"age": "0+", "imdb": 7.7}, "director": "Кріс Коламбус", "languages": ["uk", "en"]}
11	4	Земля: один дивовижний день	55.00	25	BBC Earth	Один день з життя планети	{"tags": ["family", "nature"], "tech": {"audio": "5.1", "quality": "4K", "duration_min": 94}, "year": 2017, "rating": {"age": "0+", "imdb": 7.5}, "director": "Пітер Вебер", "languages": ["uk", "en"]}
4	2	Інтерстеллар	99.00	95	Warner Bros	Подорож крізь червоточину	{"tags": ["oscar", "popular", "imax"], "tech": {"audio": "Atmos", "quality": "4K", "duration_min": 169}, "year": 2014, "rating": {"age": "12+", "imdb": 8.7}, "director": "Крістофер Нолан", "languages": ["uk", "en"]}
6	2	Матриця	49.00	57	Warner Bros	Червона чи синя пігулка	{"tags": ["classic", "oscar"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 136}, "year": 1999, "rating": {"age": "16+", "imdb": 8.7}, "director": "Вачовскі", "languages": ["uk", "en"]}
12	5	Коко	75.00	88	Pixar	Музика, родина і Країна мертвих	{"tags": ["oscar", "family"], "tech": {"audio": "Atmos", "quality": "4K", "duration_min": 105}, "year": 2017, "rating": {"age": "6+", "imdb": 8.4}, "director": "Лі Анкрич", "languages": ["uk", "en", "es"]}
10	3	Великий Лебовскі	45.00	0	Working Title	Чувак і вкрадений килим	{"tags": ["cult", "new"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 117}, "year": 1998, "rating": {"age": "18+", "imdb": 8.1}, "director": "Брати Коен", "languages": ["uk", "en"]}
9	3	Маска	39.00	0	New Line	Зелена маска змінює все	{"tech": {"audio": "stereo", "quality": "HD", "duration_min": 101}, "year": 1994, "rating": {"age": "12+", "imdb": 7.0}, "director": "Чак Рассел", "languages": ["en"]}
7	2	Дюна	119.00	120	Legendary	Знижка 15 %	{"tags": ["oscar", "imax"], "tech": {"audio": "Atmos", "quality": "4K", "duration_min": 155}, "year": 2021, "promo": {"until": "2026-12-15", "discount": 15}, "rating": {"age": "12+", "imdb": 8.0}, "director": "Дені Вільнев", "languages": ["uk", "en"]}
13	5	Тачки	49.00	40	Pixar	Знижка 30 %	{"tags": ["family"], "tech": {"audio": "5.1", "quality": "FullHD", "duration_min": 117}, "year": 2006, "rating": {"age": "0+", "imdb": 7.3}, "director": "Джон Лассетер", "languages": ["uk", "en"]}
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
\.


--
-- Name: genre_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.genre_seq', 7, true);


--
-- Name: rental_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.rental_seq', 18, true);


--
-- Name: seq_genre; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.seq_genre', 6, false);


--
-- Name: seq_rental; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.seq_rental', 13, false);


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
-- Name: rentals rentals_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rentals
    ADD CONSTRAINT rentals_pk PRIMARY KEY (rental_id);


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

\unrestrict Aihq18KIjw7iy2LZTGZ6kBo6f3XibseiNDZk1AIihSwGXMZJ1wSdSgHK5LVBejh

