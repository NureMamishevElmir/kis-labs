using DomainEntity.Entities.Models;
using Infrastructure.Configurations;
using Infrastructure.Factories;
using NpgsqlTypes;
using Repository.Repositories.Interfaces;

namespace Repository.Repositories;

public class EditorRepository : NpgsqlRepositoryBase, IEditorRepository
{
    private const string SelectByGenreSql = """
        SELECT e.editor_id, e.full_name, e.email, e.genre_id, e.information
          FROM editors e
          JOIN genres g ON g.genre_id = e.genre_id
         WHERE g.genre_id = @p_genre_id
         ORDER BY e.full_name
        """;

    public EditorRepository(INpgsqlConnectionFactory connectionFactory, IApiConfiguration apiConfiguration)
        : base(connectionFactory, apiConfiguration)
    {
    }

    public Task<List<Editor>> GetByGenreAsync(int genreId)
    {
        return QueryAsync(SelectByGenreSql, reader => new Editor
        {
            Id = GetInt(reader, 0),
            FullName = reader.GetString(1),
            Email = GetStringOrNull(reader, 2),
            GenreId = GetInt(reader, 3),
            Information = GetStringOrNull(reader, 4)
        }, parameters => parameters.AddWithValue("p_genre_id", NpgsqlDbType.Numeric, genreId));
    }
}
