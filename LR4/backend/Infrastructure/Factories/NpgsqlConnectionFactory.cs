using Microsoft.Extensions.Configuration;
using Npgsql;

namespace Infrastructure.Factories;

/// <summary>
/// Відкриває з'єднання Npgsql з базою даних cinema (ConnectionStrings:DefaultConnection).
/// Без явної транзакції кожна команда фіксується автоматично.
/// </summary>
public class NpgsqlConnectionFactory : INpgsqlConnectionFactory
{
    private readonly NpgsqlDataSource _dataSource;

    public NpgsqlConnectionFactory(IConfiguration configuration)
    {
        var connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("ConnectionStrings:DefaultConnection is not configured");

        _dataSource = NpgsqlDataSource.Create(connectionString);
    }

    public async Task<NpgsqlConnection> CreateOpenConnectionAsync(CancellationToken cancellationToken = default)
    {
        return await _dataSource.OpenConnectionAsync(cancellationToken);
    }
}
