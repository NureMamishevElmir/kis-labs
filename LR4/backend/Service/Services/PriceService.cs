using Infrastructure.Configurations;
using Microsoft.Extensions.Logging;
using Repository.Repositories.Interfaces;
using Service.Models;
using Service.Services.Interfaces;

namespace Service.Services;

/// <summary>
/// Lab point 4: cinema_pkg.change_price checks business rules on the server and raises
/// user-defined exceptions (E2020..E2025); they reach the client as DbServerException → HTTP 400.
/// </summary>
public class PriceService : IPriceService
{
    private readonly ILogger<PriceService> _logger;
    private readonly IFilmRepository _filmRepository;
    private readonly IApiConfiguration _apiConfiguration;

    public PriceService(ILogger<PriceService> logger,
        IFilmRepository filmRepository,
        IApiConfiguration apiConfiguration)
    {
        _logger = logger;
        _filmRepository = filmRepository;
        _apiConfiguration = apiConfiguration;
    }

    public async Task<PriceChangeResultDataExchange> ChangePriceAsync(PriceChangeRequest request)
    {
        var before = await _filmRepository.GetByIdAsync(request.FilmId);

        var after = await _filmRepository.ChangePriceAsync(request.FilmId, request.Delta);

        _logger.LogInformation("CHANGE_PRICE film {FilmId}, delta {Delta}", request.FilmId, request.Delta);

        return new PriceChangeResultDataExchange
        {
            FilmId = request.FilmId,
            FilmTitle = after?.Title ?? before?.Title ?? $"#{request.FilmId}",
            OldPrice = before?.Price ?? 0,
            NewPrice = after?.Price ?? 0,
            RolledBack = _apiConfiguration.RollbackWrites
        };
    }
}
