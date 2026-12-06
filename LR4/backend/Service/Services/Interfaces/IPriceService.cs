using Service.Models;

namespace Service.Services.Interfaces;

public interface IPriceService
{
    Task<PriceChangeResultDataExchange> ChangePriceAsync(PriceChangeRequest request);
}
