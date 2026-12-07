# КІС — лабораторні роботи (PostgreSQL, база cinema)

Дисципліна «Корпоративні інформаційні системи», ХНУРЕ, ПЗПІ-23-6, варіант 13.

- LR1 — підпрограми (функції, процедури)
- LR2 — курсори, пакет (схема), виключення
- LR3 — тригери
- LR4 — клієнтський застосунок (ASP.NET Core + React), запуск описано в LR4/README.md

## Скрипти

| Файл | Призначення |
|---|---|
| `LR1/base.sql` | початковий стан бази: таблиці `genres`, `editors`, `films`, `rentals` і дані з ПЗ1-2 |
| `LR1/steps.sql` | функції та процедури ЛР1 (`less_than_avg`, `genre_studios`, `count_films`, `ins_rental`, …) і їх виклики |
| `LR2/base.sql` | дамп бази після ЛР1 (`pg_dump`, PostgreSQL 18) |
| `LR2/steps.sql` | курсори, виключення з власними кодами, пакет `cinema_pkg` (схема) |
| `LR3/base.sql` | дамп бази після ЛР2 (`pg_dump`, PostgreSQL 18) |
| `LR3/steps.sql` | тригери: каскадні зміни, аудит, перевірка повноважень, бізнес-правила (`KEEP_LAST_FILM`) |
| `LR4/db/cinema_pkg.sql` | серверна частина для клієнтського застосунку: схема `cinema_pkg` з процедурами й функціями |

Кроки в `steps.sql` розділено рядками `--@@ NN …` у порядку виконання роботи.

## Запуск скриптів

```bash
docker run -d --name kis_pg -p 5433:5432 -e POSTGRES_USER=cinema -e POSTGRES_PASSWORD=cinema -e POSTGRES_DB=cinema postgres:18

# ЛР1
psql "postgresql://cinema:cinema@localhost:5433/cinema" -f LR1/base.sql
psql "postgresql://cinema:cinema@localhost:5433/cinema" -f LR1/steps.sql

# ЛР2 і ЛР3 – на базі після попередньої роботи (base.sql) або продовжуючи ту саму базу
psql "postgresql://cinema:cinema@localhost:5433/cinema" -f LR2/steps.sql
psql "postgresql://cinema:cinema@localhost:5433/cinema" -f LR3/steps.sql
```

Дампи `base.sql` ЛР2 і ЛР3 відновлюються в порожню базу клієнтом `psql` версії 18.
