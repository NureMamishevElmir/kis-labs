using Service.Models;

namespace Service.Services.Interfaces;

public interface IRentalService
{
    Task<long> GetNextOrderNoAsync();

    Task<RentalResultDataExchange> CreateRentalAsync(RentalRequest request);
}
