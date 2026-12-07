using DomainEntity.Entities.Models;

namespace Repository.Repositories.Interfaces;

public interface IRentalRepository
{
    /// <summary>RENTALS JOIN FILMS для одного фільму.</summary>
    Task<List<Rental>> GetByFilmAsync(int filmId);

    Task<long> GetNextOrderNoAsync();

    /// <summary>
    /// cinema_pkg.ins_rental(p_order, p_film_id, p_quantity [, p_date]).
    /// Повертає фільм одразу після виклику (кількість ліцензій уже зменшено).
    /// </summary>
    Task<Film?> InsertAsync(long orderNo, int filmId, int quantity, DateTime? rentDate);
}
