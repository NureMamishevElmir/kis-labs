using Microsoft.Extensions.Logging;
using Repository.Repositories.Interfaces;
using Service.Mapping;
using Service.Models;
using Service.Services.Interfaces;

namespace Service.Services;

/// <summary>Lab point 3: execution of CINEMA_PKG functions and returning their results.</summary>
public class AnalyticsService : IAnalyticsService
{
    private readonly ILogger<AnalyticsService> _logger;
    private readonly IGenreRepository _genreRepository;
    private readonly IFilmRepository _filmRepository;

    public AnalyticsService(ILogger<AnalyticsService> logger,
        IGenreRepository genreRepository,
        IFilmRepository filmRepository)
    {
        _logger = logger;
        _genreRepository = genreRepository;
        _filmRepository = filmRepository;
    }

    public async Task<GenreStudiosDataExchange> GetGenreStudiosAsync(string genre)
    {
        var studios = await _genreRepository.GetStudiosAsync(genre);

        return new GenreStudiosDataExchange
        {
            Genre = genre,
            Studios = studios,
            StudioList = string.IsNullOrEmpty(studios)
                ? []
                : studios.Split(',', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries).ToList()
        };
    }

    public async Task<LessThanAvgDataExchange> GetLessThanAvgAsync()
    {
        return new LessThanAvgDataExchange
        {
            Count = await _filmRepository.GetLessThanAvgCountAsync(),
            AveragePrice = await _filmRepository.GetAveragePriceAsync()
        };
    }

    public async Task<CountFilmsDataExchange> CountFilmsAsync(decimal price)
    {
        var count = await _filmRepository.GetCountCheaperThanAsync(price);
        var films = await _filmRepository.GetCheaperThanAsync(price);

        return new CountFilmsDataExchange
        {
            Price = price,
            Count = count,
            Films = films.Select(x => x.ToDataExchange()).ToList()
        };
    }
}
