using Service.Models;

namespace Service.Services.Interfaces;

public interface ICatalogService
{
    Task<List<GenreDataExchange>> GetGenresAsync();

    Task<List<FilmDataExchange>> GetFilmsAsync();

    Task<List<FilmDataExchange>> GetFilmsByGenreAsync(int genreId);

    Task<List<RentalDataExchange>> GetRentalsByFilmAsync(int filmId);

    Task<List<EditorDataExchange>> GetEditorsByGenreAsync(int genreId);
}
