using Asp.Versioning;
using Contracts.Http.Response;
using Microsoft.AspNetCore.Mvc;
using Service.Models;
using Service.Services.Interfaces;
using Web.Api.Constants;

namespace Web.Api.Controllers;

/// <summary>Lab point 4: cinema_pkg.change_price; server exceptions are turned into HTTP 400 by ErrorHandlingMiddleware.</summary>
[ApiController]
[ApiVersion("1.0")]
[Route(Routes.PriceApi)]
public class PriceController : ControllerBase
{
    private readonly ILogger<PriceController> _logger;
    private readonly IPriceService _priceService;

    public PriceController(ILogger<PriceController> logger, IPriceService priceService)
    {
        _logger = logger;
        _priceService = priceService;
    }

    [HttpPost("change")]
    public async Task<ResponseWithData<PriceChangeResultDataExchange>> ChangePriceAsync([FromBody] PriceChangeRequest request)
    {
        var response = await _priceService.ChangePriceAsync(request);

        return ResponseWithData<PriceChangeResultDataExchange>.Ok(response, "Ціну змінено");
    }
}
