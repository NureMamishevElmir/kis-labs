using DomainEntity.Entities.Models;
using Infrastructure.Configurations;
using Infrastructure.Factories;
using NpgsqlTypes;
using Repository.Repositories.Interfaces;

namespace Repository.Repositories;

public class GenreRepository : NpgsqlRepositoryBase, IGenreRepository
{
    private const string SelectAllSql = """
        SELECT g.genre_id, g.name, g.info, COUNT(f.film_id) AS films_count
          FROM genres g
          LEFT JOIN films f ON f.genre_id = g.genre_id
         GROUP BY g.genre_id, g.name, g.info
         ORDER BY g.genre_id
        """;

    public GenreRepository(INpgsqlConnectionFactory connectionFactory, IApiConfiguration apiConfiguration)
        : base(connectionFactory, apiConfiguration)
    {
    }

    public Task<List<Genre>> GetAllAsync()
    {
        return QueryAsync(SelectAllSql, reader => new Genre
        {
            Id = GetInt(reader, 0),
            Name = reader.GetString(1),
            Info = GetStringOrNull(reader, 2),
            FilmsCount = GetInt(reader, 3)
        });
    }

    public Task<string?> GetStudiosAsync(string genreName)
    {
        return ExecuteAsync(async connection =>
        {
            await using var command = CreateCommand(connection, "SELECT cinema_pkg.genre_studios(@p_genre)");
            command.Parameters.AddWithValue("p_genre", NpgsqlDbType.Varchar, genreName);

            var value = await command.ExecuteScalarAsync();

            return value is null or DBNull ? null : (string)value;
        });
    }
}
