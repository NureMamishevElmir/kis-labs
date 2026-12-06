-- Початковий стан бази даних онлайн-кінотеатру (PostgreSQL): таблиці й дані з ПЗ1-2.
-- Виконується від імені власника cinema в базі cinema.
CREATE TABLE genres (
  genre_id  NUMERIC(4)   NOT NULL CONSTRAINT genres_pk PRIMARY KEY,
  name      VARCHAR(20)  NOT NULL,
  info      VARCHAR(40)  DEFAULT NULL
);
CREATE TABLE editors (
  editor_id   NUMERIC(5)   NOT NULL CONSTRAINT editors_pk PRIMARY KEY,
  full_name   VARCHAR(30)  NOT NULL,
  email       VARCHAR(40)  CONSTRAINT editors_email_uk UNIQUE,
  genre_id    NUMERIC(4)   NOT NULL
              CONSTRAINT editors_genre_fk REFERENCES genres (genre_id),
  information VARCHAR(40),
  CONSTRAINT editors_email_ck CHECK (email LIKE '%_@_%')
);
CREATE TABLE films (
  film_id     NUMERIC(4)    NOT NULL CONSTRAINT films_pk PRIMARY KEY,
  genre_id    NUMERIC(4)    NOT NULL
              CONSTRAINT films_genre_fk REFERENCES genres (genre_id),
  title       VARCHAR(30)   NOT NULL,
  price       NUMERIC(10,2) CONSTRAINT films_price_ck CHECK (price >= 0),
  licenses    INTEGER DEFAULT 1 CONSTRAINT films_lic_ck CHECK (licenses >= 0),
  studio      VARCHAR(20),
  description VARCHAR(50),
  extra_info  JSONB
);
CREATE TABLE rentals (
  rental_id  NUMERIC(6)  NOT NULL CONSTRAINT rentals_pk PRIMARY KEY,
  order_no   NUMERIC(6),
  film_id    NUMERIC(4)  NOT NULL
             CONSTRAINT rentals_film_fk REFERENCES films (film_id),
  rent_date  TIMESTAMP(0) DEFAULT LOCALTIMESTAMP(0) NOT NULL,
  quantity   INTEGER DEFAULT 1 CONSTRAINT rentals_qty_ck CHECK (quantity > 0)
);

INSERT INTO genres VALUES (1, 'Драма', 'Глибокі історії про людей');
INSERT INTO genres VALUES (2, 'Фантастика', 'Наукова фантастика та фентезі');
INSERT INTO genres VALUES (3, 'Комедія', NULL);
INSERT INTO genres VALUES (4, 'Документальний', 'Науково-популярне кіно');
INSERT INTO genres VALUES (5, 'Анімація', 'Мультфільми для всієї родини');
INSERT INTO editors VALUES (1, 'Олена Коваленко', 'o.kovalenko@kino.ua', 1, 'Головний редактор розділу');
INSERT INTO editors VALUES (2, 'Андрій Шевчук', 'a.shevchuk@kino.ua', 2, 'Куратор добірок sci-fi');
INSERT INTO editors VALUES (3, 'Марія Бондар', 'm.bondar@kino.ua', 3, NULL);
INSERT INTO editors VALUES (4, 'Ігор Мельник', 'i.melnyk@kino.ua', 2, 'Модератор відгуків');
INSERT INTO films VALUES (1, 1, 'Втеча з Шоушенка', 79, 50, 'Castle Rock', 'Історія надії за ґратами',
  '{"year":1994,"director":"Френк Дарабонт","tech":{"duration_min":142,"quality":"FullHD","audio":"5.1"},"rating":{"imdb":9.3,"age":"16+"},"languages":["uk","en"],"tags":["classic","popular"],"promo":{"discount":20,"until":"2026-12-31"}}');
INSERT INTO films VALUES (2, 1, 'Зелена миля', 69, 40, 'Castle Rock', 'Наглядач і незвичайний в''язень',
  '{"year":1999,"director":"Френк Дарабонт","tech":{"duration_min":189,"quality":"FullHD","audio":"5.1"},"rating":{"imdb":8.6,"age":"16+"},"languages":["uk","en"],"tags":["classic","popular"]}');
INSERT INTO films VALUES (3, 1, 'Форрест Гамп', 59, 30, 'Paramount', 'Життя як коробка цукерок',
  '{"year":1994,"director":"Роберт Земекіс","tech":{"duration_min":142,"quality":"4K","audio":"5.1"},"rating":{"imdb":8.8,"age":"12+"},"languages":["uk","en","pl"],"tags":["oscar","classic"]}');
INSERT INTO films VALUES (4, 2, 'Інтерстеллар', 99, 100, 'Warner Bros', 'Подорож крізь червоточину',
  '{"year":2014,"director":"Крістофер Нолан","tech":{"duration_min":169,"quality":"4K","audio":"Atmos"},"rating":{"imdb":8.7,"age":"12+"},"languages":["uk","en"],"tags":["oscar","popular","imax"]}');
INSERT INTO films VALUES (5, 2, 'Початок', 89, 80, 'Warner Bros', 'Крадіжка ідей уві сні',
  '{"year":2010,"director":"Крістофер Нолан","tech":{"duration_min":148,"quality":"4K","audio":"5.1"},"rating":{"imdb":8.8,"age":"16+"},"languages":["uk","en"],"tags":["oscar","popular"]}');
INSERT INTO films VALUES (6, 2, 'Матриця', 49, 60, 'Warner Bros', 'Червона чи синя пігулка',
  '{"year":1999,"director":"Вачовскі","tech":{"duration_min":136,"quality":"FullHD","audio":"5.1"},"rating":{"imdb":8.7,"age":"16+"},"languages":["uk","en"],"tags":["classic","oscar"]}');
INSERT INTO films VALUES (7, 2, 'Дюна', 119, 120, 'Legendary', 'Спадкоємець пустельної планети',
  '{"year":2021,"director":"Дені Вільнев","tech":{"duration_min":155,"quality":"4K","audio":"Atmos"},"rating":{"imdb":8.0,"age":"12+"},"languages":["uk","en"],"tags":["oscar","imax"],"promo":{"discount":15,"until":"2026-12-15"}}');
INSERT INTO films VALUES (8, 3, 'Сам удома', 39, 70, '20th Century', 'Різдвяні пригоди Кевіна',
  '{"year":1990,"director":"Кріс Коламбус","tech":{"duration_min":103,"quality":"HD","audio":"stereo"},"rating":{"imdb":7.7,"age":"0+"},"languages":["uk","en"],"tags":["family","classic"]}');
INSERT INTO films VALUES (9, 3, 'Маска', 39, 30, 'New Line', 'Зелена маска змінює все',
  '{"year":1994,"director":"Чак Рассел","tech":{"duration_min":101,"quality":"HD","audio":"stereo"},"rating":{"imdb":7.0,"age":"12+"},"languages":["en"]}');
INSERT INTO films VALUES (10, 3, 'Великий Лебовскі', 45, 20, 'Working Title', 'Чувак і вкрадений килим',
  '{"year":1998,"director":"Брати Коен","tech":{"duration_min":117,"quality":"FullHD","audio":"5.1"},"rating":{"imdb":8.1,"age":"18+"},"languages":["uk","en"],"tags":["cult","new"]}');
INSERT INTO films VALUES (11, 4, 'Земля: один дивовижний день', 55, 25, 'BBC Earth', 'Один день з життя планети',
  '{"year":2017,"director":"Пітер Вебер","tech":{"duration_min":94,"quality":"4K","audio":"5.1"},"rating":{"imdb":7.5,"age":"0+"},"languages":["uk","en"],"tags":["family","nature"]}');
INSERT INTO films VALUES (12, 5, 'Коко', 75, 90, 'Pixar', 'Музика, родина і Країна мертвих',
  '{"year":2017,"director":"Лі Анкрич","tech":{"duration_min":105,"quality":"4K","audio":"Atmos"},"rating":{"imdb":8.4,"age":"6+"},"languages":["uk","en","es"],"tags":["oscar","family"]}');
INSERT INTO films VALUES (13, 5, 'Тачки', 49, 40, 'Pixar', 'Пригоди гоночного автомобіля',
  '{"year":2006,"director":"Джон Лассетер","tech":{"duration_min":117,"quality":"FullHD","audio":"5.1"},"rating":{"imdb":7.3,"age":"0+"},"languages":["uk","en"],"tags":["family"]}');
INSERT INTO rentals VALUES (1, 1001, 4, LOCALTIMESTAMP(0) - INTERVAL '3 days', 2);
INSERT INTO rentals VALUES (2, 1001, 7, LOCALTIMESTAMP(0) - INTERVAL '3 days', 1);
INSERT INTO rentals VALUES (3, 1002, 1, LOCALTIMESTAMP(0) - INTERVAL '2 days', 1);
INSERT INTO rentals VALUES (4, 1002, 3, LOCALTIMESTAMP(0) - INTERVAL '2 days', 1);
INSERT INTO rentals VALUES (5, 1003, 5, LOCALTIMESTAMP(0) - INTERVAL '1 day', 3);
INSERT INTO rentals VALUES (6, 1003, 6, LOCALTIMESTAMP(0) - INTERVAL '1 day', 1);
INSERT INTO rentals VALUES (7, 1004, 2, LOCALTIMESTAMP(0) - INTERVAL '2 hours', 1);
INSERT INTO rentals VALUES (8, 1004, 8, LOCALTIMESTAMP(0) - INTERVAL '2 hours', 2);
INSERT INTO rentals VALUES (9, 1005, 4, LOCALTIMESTAMP(0) - INTERVAL '30 minutes', 1);
INSERT INTO rentals VALUES (10, 1005, 10, LOCALTIMESTAMP(0) - INTERVAL '30 minutes', 1);
INSERT INTO rentals VALUES (11, 1006, 12, LOCALTIMESTAMP(0) - INTERVAL '10 minutes', 2);
INSERT INTO rentals VALUES (12, 1006, 7, LOCALTIMESTAMP(0) - INTERVAL '10 minutes', 1);
CREATE SEQUENCE seq_genre START WITH 6;
CREATE SEQUENCE seq_rental START WITH 13;
CREATE INDEX name_genre_idx ON genres (name);
CREATE INDEX rentals_date_idx ON rentals (rent_date);
