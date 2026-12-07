using Infrastructure.Configurations;
using Microsoft.Extensions.Logging;
using Repository.Repositories.Interfaces;
using Service.Models;
using Service.Services.Interfaces;

namespace Service.Services;

/// <summary>Вимога 2: виклик збереженої процедури cinema_pkg.ins_rental з параметрами від клієнта.</summary>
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

        // Наявність фільму тут не перевіряється: процедура сама збуджує E2020.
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
