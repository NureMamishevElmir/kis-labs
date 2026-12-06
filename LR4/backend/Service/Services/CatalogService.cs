using Microsoft.Extensions.Logging;
using Repository.Repositories.Interfaces;
using Service.Mapping;
using Service.Models;
using Service.Services.Interfaces;

namespace Service.Services;

/// <summary>Lab point 1: master-detail view of related tables GENRES → FILMS → RENTALS (+ EDITORS).</summary>
public class CatalogService : ICatalogService
{
    private readonly ILogger<CatalogService> _logger;
    private readonly IGenreRepository _genreRepository;
    private readonly IFilmRepository _filmRepository;
    private readonly IRentalRepository _rentalRepository;
    private readonly IEditorRepository _editorRepository;

    public CatalogService(ILogger<CatalogService> logger,
        IGenreRepository genreRepository,
        IFilmRepository filmRepository,
        IRentalRepository rentalRepository,
        IEditorRepository editorRepository)
    {
        _logger = logger;
        _genreRepository = genreRepository;
        _filmRepository = filmRepository;
        _rentalRepository = rentalRepository;
        _editorRepository = editorRepository;
    }

    public async Task<List<GenreDataExchange>> GetGenresAsync()
    {
        var genres = await _genreRepository.GetAllAsync();

        return genres.Select(x => x.ToDataExchange()).ToList();
    }

    public async Task<List<FilmDataExchange>> GetFilmsAsync()
    {
        var films = await _filmRepository.GetAllAsync();

        return films.Select(x => x.ToDataExchange()).ToList();
    }

    public async Task<List<FilmDataExchange>> GetFilmsByGenreAsync(int genreId)
    {
        var films = await _filmRepository.GetByGenreAsync(genreId);

        return films.Select(x => x.ToDataExchange()).ToList();
    }

    public async Task<List<RentalDataExchange>> GetRentalsByFilmAsync(int filmId)
    {
        var rentals = await _rentalRepository.GetByFilmAsync(filmId);

        return rentals.Select(x => x.ToDataExchange()).ToList();
    }

    public async Task<List<EditorDataExchange>> GetEditorsByGenreAsync(int genreId)
    {
        var editors = await _editorRepository.GetByGenreAsync(genreId);

        return editors.Select(x => x.ToDataExchange()).ToList();
    }
}
