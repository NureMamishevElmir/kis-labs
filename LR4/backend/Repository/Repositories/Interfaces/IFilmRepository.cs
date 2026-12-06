using DomainEntity.Entities.Models;

namespace Repository.Repositories.Interfaces;

public interface IFilmRepository
{
    Task<List<Film>> GetAllAsync();

    /// <summary>FILMS JOIN GENRES LEFT JOIN (RENTALS aggregate), JSON_VALUE fields from extra_info.</summary>
    Task<List<Film>> GetByGenreAsync(int genreId);

    Task<Film?> GetByIdAsync(int filmId);

    /// <summary>cinema_pkg.less_than_avg — films cheaper than the average price.</summary>
    Task<int> GetLessThanAvgCountAsync();

    /// <summary>cinema_pkg.count_films(p_price) — films cheaper than p_price.</summary>
    Task<int> GetCountCheaperThanAsync(decimal price);

    Task<decimal> GetAveragePriceAsync();

    Task<List<Film>> GetCheaperThanAsync(decimal price);

    /// <summary>cinema_pkg.change_price(p_film_id, p_delta). Returns the film as seen right after the call.</summary>
    Task<Film?> ChangePriceAsync(int filmId, decimal delta);
}
