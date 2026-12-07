using System.Data.Common;
using DomainEntity.Exceptions;
using Infrastructure.Configurations;
using Infrastructure.Factories;
using Npgsql;

namespace Repository.Repositories;

/// <summary>
/// Спільні методи роботи з Npgsql: параметризовані команди, читання, виклики зі зміною даних (з можливим відкоченням),
/// перетворення користувацьких помилок сервера (клас SQLSTATE E2) на <see cref="DbServerException"/>.
/// </summary>
public abstract class NpgsqlRepositoryBase
{
    private readonly INpgsqlConnectionFactory _connectionFactory;
    private readonly IApiConfiguration _apiConfiguration;

    protected NpgsqlRepositoryBase(INpgsqlConnectionFactory connectionFactory, IApiConfiguration apiConfiguration)
    {
        _connectionFactory = connectionFactory;
        _apiConfiguration = apiConfiguration;
    }

    protected static NpgsqlCommand CreateCommand(NpgsqlConnection connection, string commandText)
    {
        var command = connection.CreateCommand();
        command.CommandText = commandText;

        return command;
    }

    /// <summary>Виконує SELECT і перетворює кожен рядок.</summary>
    protected Task<List<T>> QueryAsync<T>(string sql, Func<DbDataReader, T> map,
        Action<NpgsqlParameterCollection>? bind = null)
    {
        return ExecuteAsync(async connection =>
        {
            await using var command = CreateCommand(connection, sql);
            bind?.Invoke(command.Parameters);

            return await ReadAllAsync(command, map);
        });
    }

    protected static async Task<List<T>> ReadAllAsync<T>(NpgsqlCommand command, Func<DbDataReader, T> map)
    {
        var result = new List<T>();
        await using var reader = await command.ExecuteReaderAsync();
        while (await reader.ReadAsync())
        {
            result.Add(map(reader));
        }

        return result;
    }

    /// <summary>Читання даних через відкрите з'єднання (SELECT, функції cinema_pkg).</summary>
    protected async Task<TResult> ExecuteAsync<TResult>(Func<NpgsqlConnection, Task<TResult>> action)
    {
        try
        {
            await using var connection = await _connectionFactory.CreateOpenConnectionAsync();

            return await action(connection);
        }
        catch (PostgresException exception) when (DbErrorCodes.IsUserDefined(exception.SqlState))
        {
            throw ToServerException(exception);
        }
    }

    /// <summary>
    /// Зміна даних (процедури cinema_pkg). Зазвичай кожна команда фіксується автоматично;
    /// з ApiConfiguration:RollbackWrites = true усе виконується в одній транзакції, яку відкочують.
    /// </summary>
    protected async Task<TResult> ExecuteWriteAsync<TResult>(Func<NpgsqlConnection, Task<TResult>> action)
    {
        try
        {
            await using var connection = await _connectionFactory.CreateOpenConnectionAsync();
            await using var transaction = _apiConfiguration.RollbackWrites ? await connection.BeginTransactionAsync() : null;

            var result = await action(connection);

            if (transaction is not null)
            {
                await transaction.RollbackAsync();
            }

            return result;
        }
        catch (PostgresException exception) when (DbErrorCodes.IsUserDefined(exception.SqlState))
        {
            throw ToServerException(exception);
        }
    }

    protected static string? GetStringOrNull(DbDataReader reader, int ordinal) =>
        reader.IsDBNull(ordinal) ? null : reader.GetString(ordinal);

    protected static int GetInt(DbDataReader reader, int ordinal) =>
        reader.IsDBNull(ordinal) ? 0 : Convert.ToInt32(reader.GetValue(ordinal));

    /// <summary>PostgresException.MessageText – текст, переданий у RAISE EXCEPTION, без коду.</summary>
    private static DbServerException ToServerException(PostgresException exception)
    {
        return new DbServerException(exception.SqlState, exception.MessageText, exception);
    }
}
