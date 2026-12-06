using Infrastructure.Configurations;
using Microsoft.Extensions.Logging;
using Repository.Repositories.Interfaces;
using Service.Models;
using Service.Services.Interfaces;

namespace Service.Services;

/// <summary>Lab point 2: call of the stored procedure cinema_pkg.ins_rental with parameters from the client.</summary>
public class RentalService : IRentalService
{
    private readonly ILogger<RentalService> _logger;
    private readonly IRentalRepository _rentalRepository;
    private readonly IFilmRepository _filmRepository;
    private readonly IApiConfiguration _apiConfiguration;

    public RentalService(ILogger<RentalService> logger,
        IRentalRepository rentalRepository,
        IFilmRepository filmRepository,
        IApiConfiguration apiConfiguration)
    {
        _logger = logger;
        _rentalRepository = rentalRepository;
        _filmRepository = filmRepository;
        _apiConfiguration = apiConfiguration;
    }

    public Task<long> GetNextOrderNoAsync()
    {
        return _rentalRepository.GetNextOrderNoAsync();
    }

    public async Task<RentalResultDataExchange> CreateRentalAsync(RentalRequest request)
    {
        var before = await _filmRepository.GetByIdAsync(request.FilmId);

        // A missing film is not checked here on purpose: the procedure raises E2020 itself.
        var after = await _rentalRepository.InsertAsync(request.OrderNo, request.FilmId, request.Quantity, request.RentDate);

        _logger.LogInformation("INS_RENTAL order {OrderNo}, film {FilmId}, quantity {Quantity}",
            request.OrderNo, request.FilmId, request.Quantity);

        return new RentalResultDataExchange
        {
            OrderNo = request.OrderNo,
            FilmId = request.FilmId,
            FilmTitle = after?.Title ?? before?.Title ?? $"#{request.FilmId}",
            Quantity = request.Quantity,
            LicensesBefore = before?.Licenses ?? 0,
            LicensesAfter = after?.Licenses ?? 0,
            RolledBack = _apiConfiguration.RollbackWrites
        };
    }
}
