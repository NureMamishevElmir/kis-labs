using DomainEntity.Entities.Models;

namespace Repository.Repositories.Interfaces;

public interface IRentalRepository
{
    /// <summary>RENTALS JOIN FILMS for one film.</summary>
    Task<List<Rental>> GetByFilmAsync(int filmId);

    Task<long> GetNextOrderNoAsync();

    /// <summary>
    /// cinema_pkg.ins_rental(p_order, p_film_id, p_quantity [, p_date]).
    /// Returns the film as seen right after the call (licenses already decreased).
    /// </summary>
    Task<Film?> InsertAsync(long orderNo, int filmId, int quantity, DateTime? rentDate);
}
