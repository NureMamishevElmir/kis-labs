# ЛР4 — клієнтський застосунок до БД «Онлайн-кінотеатр» (PostgreSQL, база cinema)

Backend — ASP.NET Core Web API (.NET 8, драйвер Npgsql), багатошарова архітектура: контролери, сервіси, репозиторії.
Frontend — Vite + React + TypeScript + Tailwind (компоненти в стилі shadcn/ui), @tanstack/react-query, react-router-dom.

## Запуск

Потрібно: запущений PostgreSQL з базою `cinema` (контейнер `kis_pg`, порт 5433, користувач `cinema/cinema`; серверна частина – `db/cinema_pkg.sql`), .NET SDK 8, Node.js.

```bash
# 1. Backend (API на http://localhost:5080, Swagger: http://localhost:5080/swagger)
cd backend
dotnet build CinemaService.sln
dotnet run --project Web.Api --launch-profile http

# 2. Frontend (http://localhost:5173), в іншому терміналі
cd frontend
npm install
npm run dev
```

Рядок підключення — `backend/Web.Api/appsettings.json` → `ConnectionStrings:DefaultConnection`.
Адреса API для фронтенду — `frontend/.env` → `VITE_API_URL`.

Демо-режим без змін у БД: `ApiConfiguration:RollbackWrites = true` (або змінна середовища
`ApiConfiguration__RollbackWrites=true`) — виклики процедур виконуються в транзакції, яку потім відкочують.

## Структура

```
backend/CinemaService.sln
  Contracts/       ResponseWithData<T> — обгортка відповіді { data, infoMessage, isSuccess, errorCode }
  DomainEntity/    Entities/Models (Genre, Film, Rental, Editor); Exceptions (DbServerException, коди SQLSTATE E2020..E2042)
  Infrastructure/  ApiConfiguration, NpgsqlConnectionFactory, DI
  Repository/      репозиторії на Npgsql (SQL з JOIN, виклики функцій `SELECT cinema_pkg.…()` і процедур `CALL cinema_pkg.…()`)
  Service/         сервіси Catalog / Rental / Analytics / Price, моделі *DataExchange / *Request
  Web.Api/         контролери, Routes, ErrorHandlingMiddleware, Program.cs (NLog)
frontend/src
  api/             catalog.ts, rental.ts, analytics.ts, price.ts (+ http.ts — розбір ResponseWithData, ApiError)
  pages/           CatalogPage, RentalPage, AnalyticsPage, PricePage
  components/      ui/ (button, card, table, …), shared/ (ServerErrorAlert, PageHeader, …), layout/
```

## Сторінки та вимоги лабораторної

| Сторінка | Вимога | Об'єкт БД | Endpoint |
|---|---|---|---|
| **Каталог** | 1. Перегляд пов'язаних таблиць (master-detail) | `GENRES ⟕ FILMS`, `FILMS ⋈ GENRES ⟕ RENTALS` (+ поля JSONB `extra_info ->> …`), `RENTALS ⋈ FILMS`, `EDITORS ⋈ GENRES` | `GET /api/v1/catalog/get/genres`, `…/films-by-genre`, `…/rentals-by-film`, `…/editors-by-genre` |
| **Оренда фільму** | 2. Виклик збереженої процедури з параметрами | `cinema_pkg.ins_rental(p_order, p_film_id, p_quantity [, p_date])` | `POST /api/v1/rental/create` |
| **Аналітика** | 3. Виконання функцій і показ результату | `cinema_pkg.genre_studios(p_genre)`, `cinema_pkg.less_than_avg()`, `cinema_pkg.count_films(p_price)` | `GET /api/v1/analytics/get/genre-studios`, `…/less-than-avg`, `…/count-films` |
| **Зміна ціни** | 4. Обробка виключення, згенерованого сервером | `cinema_pkg.change_price(p_film_id, p_delta)` → E2020…E2025 | `POST /api/v1/price/change` |

Обробка виключень: процедура викликає `RAISE EXCEPTION '…' USING ERRCODE = 'E20xx'` → репозиторій перетворює
`PostgresException` з SQLSTATE класу E2 на `DbServerException` → `ErrorHandlingMiddleware` повертає
HTTP 400 `{ errorCode: 2021, infoMessage: "Негативна ціна", data: { sqlState: "E2021", title, hint, exceptionName } }` →
фронтенд показує червоне повідомлення з кодом і текстом сервера. Інші помилки СУБД — HTTP 500 («Системна помилка СУБД»).
Обробляються також коди тригерів ЛР3: E2041 / E2042 (`KEEP_LAST_FILM`).

Сценарії для перевірки є прямо на сторінках (кнопки «Сценарії для перевірки»), наприклад:
`change_price(1, 100)` → E2021, `ins_rental(…, 1, 1000)` → E2030, `ins_rental(…, 8, 70)` → E2041.
