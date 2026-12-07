using DomainEntity.Entities.Models;
using Infrastructure.Configurations;
using Infrastructure.Factories;
using NpgsqlTypes;
using Repository.Repositories.Interfaces;

namespace Repository.Repositories;

public class RentalRepository : NpgsqlRepositoryBase, IRentalRepository
{
    private const string SelectByFilmSql = """
        SELECT r.rental_id, r.order_no, r.film_id, r.rent_date, r.quantity, f.price
          FROM rentals r
          JOIN films f ON f.film_id = r.film_id
         WHERE r.film_id = @p_film_id
         ORDER BY r.rent_date DESC, r.rental_id DESC
        """;

    public RentalRepository(INpgsqlConnectionFactory connectionFactory, IApiConfiguration apiConfiguration)
        : base(connectionFactory, apiConfiguration)
    {
    }

    public Task<List<Rental>> GetByFilmAsync(int filmId)
    {
        return QueryAsync(SelectByFilmSql, reader => new Rental
        {
            Id = GetInt(reader, 0),
            OrderNo = Convert.ToInt64(reader.GetValue(1)),
            FilmId = GetInt(reader, 2),
            RentDate = reader.GetDateTime(3),
            Quantity = GetInt(reader, 4),
            FilmPrice = reader.GetDecimal(5)
        }, parameters => parameters.AddWithValue("p_film_id", NpgsqlDbType.Numeric, filmId));
    }

    public Task<long> GetNextOrderNoAsync()
    {
        return ExecuteAsync(async connection =>
        {
            await using var command = CreateCommand(connection, "SELECT COALESCE(MAX(order_no), 1000) + 1 FROM rentals");

            return Convert.ToInt64(await command.ExecuteScalarAsync());
        });
    }

    public Task<Film?> InsertAsync(long orderNo, int filmId, int quantity, DateTime? rentDate)
    {
        return ExecuteWriteAsync(async connection =>
        {
            // іменована нотація: без p_date процедура використовує DEFAULT LOCALTIMESTAMP(0)
            var call = rentDate.HasValue
                ? "CALL cinema_pkg.ins_rental(p_order => @p_order, p_film_id => @p_film_id, p_quantity => @p_quantity, p_date => @p_date)"
                : "CALL cinema_pkg.ins_rental(p_order => @p_order, p_film_id => @p_film_id, p_quantity => @p_quantity)";

            await using var command = CreateCommand(connection, call);
            command.Parameters.AddWithValue("p_order", NpgsqlDbType.Numeric, orderNo);
            command.Parameters.AddWithValue("p_film_id", NpgsqlDbType.Numeric, filmId);
            command.Parameters.AddWithValue("p_quantity", NpgsqlDbType.Integer, quantity);
            if (rentDate.HasValue)
            {
                command.Parameters.AddWithValue("p_date", NpgsqlDbType.Timestamp,
                    DateTime.SpecifyKind(rentDate.Value.Date, DateTimeKind.Unspecified));
            }

            await command.ExecuteNonQueryAsync();

            return await FilmRepository.GetByIdAsync(connection, filmId);
        });
    }
}
