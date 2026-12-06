using DomainEntity.Entities.Models;

namespace Repository.Repositories.Interfaces;

public interface IGenreRepository
{
    Task<List<Genre>> GetAllAsync();

    /// <summary>cinema_pkg.genre_studios(p_genre) — comma-separated studios of the genre (NULL if none).</summary>
    Task<string?> GetStudiosAsync(string genreName);
}
