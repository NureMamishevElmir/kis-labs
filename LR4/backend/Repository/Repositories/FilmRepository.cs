using System.Data.Common;
using DomainEntity.Entities.Models;
using Infrastructure.Configurations;
using Infrastructure.Factories;
using Npgsql;
using NpgsqlTypes;
using Repository.Repositories.Interfaces;

namespace Repository.Repositories;

public class FilmRepository : NpgsqlRepositoryBase, IFilmRepository
{
    // Rental aggregates are computed in a derived table; JSON fields are read with the ->> / #>> operators.
    private const string SelectFilmsSql = """
        SELECT f.film_id, f.genre_id, g.name, f.title, f.price, f.licenses, f.studio, f.description,
               f.extra_info ->> 'year'              AS year,
               f.extra_info ->> 'director'          AS director,
               f.extra_info #>> '{rating,imdb}'     AS imdb,
               f.extra_info #>> '{tech,quality}'    AS quality,
               COALESCE(r.cnt, 0) AS rentals_count,
               COALESCE(r.qty, 0) AS rented_quantity
          FROM films f
          JOIN genres g ON g.genre_id = f.genre_id
          LEFT JOIN (SELECT film_id, COUNT(*) AS cnt, SUM(quantity) AS qty
                       FROM rentals
                      GROUP BY film_id) r ON r.film_id = f.film_id
        """;

    public FilmRepository(INpgsqlConnectionFactory connectionFactory, IApiConfiguration apiConfiguration)
        : base(connectionFactory, apiConfiguration)
    {
    }

    public Task<List<Film>> GetAllAsync()
    {
        return QueryAsync($"{SelectFilmsSql} ORDER BY f.film_id", MapFilm);
    }

    public Task<List<Film>> GetByGenreAsync(int genreId)
    {
        return QueryAsync($"{SelectFilmsSql} WHERE f.genre_id = @p_genre_id ORDER BY f.title", MapFilm,
            parameters => parameters.AddWithValue("p_genre_id", NpgsqlDbType.Numeric, genreId));
    }

    public Task<Film?> GetByIdAsync(int filmId)
    {
        return ExecuteAsync(connection => GetByIdAsync(connection, filmId));
    }

    public Task<int> GetLessThanAvgCountAsync()
    {
        return ExecuteAsync(async connection =>
        {
            await using var command = CreateCommand(connection, "SELECT cinema_pkg.less_than_avg()");

            return Convert.ToInt32(await command.ExecuteScalarAsync());
        });
    }

    public Task<int> GetCountCheaperThanAsync(decimal price)
    {
        return ExecuteAsync(async connection =>
        {
            await using var command = CreateCommand(connection, "SELECT cinema_pkg.count_films(@p_price)");
            command.Parameters.AddWithValue("p_price", NpgsqlDbType.Numeric, price);

            return Convert.ToInt32(await command.ExecuteScalarAsync());
        });
    }

    public Task<decimal> GetAveragePriceAsync()
    {
        return ExecuteAsync(async connection =>
        {
            await using var command = CreateCommand(connection, "SELECT ROUND(AVG(price), 2) FROM films");

            return Convert.ToDecimal(await command.ExecuteScalarAsync());
        });
    }

    public Task<List<Film>> GetCheaperThanAsync(decimal price)
    {
        return QueryAsync($"{SelectFilmsSql} WHERE f.price < @p_price ORDER BY f.price, f.title", MapFilm,
            parameters => parameters.AddWithValue("p_price", NpgsqlDbType.Numeric, price));
    }

    public Task<Film?> ChangePriceAsync(int filmId, decimal delta)
    {
        return ExecuteWriteAsync(async connection =>
        {
            await using var command = CreateCommand(connection, "CALL cinema_pkg.change_price(@p_film_id, @p_delta)");
            command.Parameters.AddWithValue("p_film_id", NpgsqlDbType.Numeric, filmId);
            command.Parameters.AddWithValue("p_delta", NpgsqlDbType.Numeric, delta);

            await command.ExecuteNonQueryAsync();

            return await GetByIdAsync(connection, filmId);
        });
    }

    internal static async Task<Film?> GetByIdAsync(NpgsqlConnection connection, int filmId)
    {
        await using var command = CreateCommand(connection, $"{SelectFilmsSql} WHERE f.film_id = @p_film_id");
        command.Parameters.AddWithValue("p_film_id", NpgsqlDbType.Numeric, filmId);

        var films = await ReadAllAsync(command, MapFilm);

        return films.FirstOrDefault();
    }

    private static Film MapFilm(DbDataReader reader)
    {
        return new Film
        {
            Id = GetInt(reader, 0),
            GenreId = GetInt(reader, 1),
            GenreName = GetStringOrNull(reader, 2),
            Title = reader.GetString(3),
            Price = reader.GetDecimal(4),
            Licenses = GetInt(reader, 5),
            Studio = GetStringOrNull(reader, 6),
            Description = GetStringOrNull(reader, 7),
            Year = GetStringOrNull(reader, 8),
            Director = GetStringOrNull(reader, 9),
            Imdb = GetStringOrNull(reader, 10),
            Quality = GetStringOrNull(reader, 11),
            RentalsCount = GetInt(reader, 12),
            RentedQuantity = GetInt(reader, 13)
        };
    }
}
