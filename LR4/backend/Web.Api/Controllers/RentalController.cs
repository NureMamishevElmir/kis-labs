using Asp.Versioning;
using Contracts.Http.Response;
using Microsoft.AspNetCore.Mvc;
using Service.Models;
using Service.Services.Interfaces;
using Web.Api.Constants;

namespace Web.Api.Controllers;

/// <summary>Lab point 2: stored procedure cinema_pkg.ins_rental with parameters from the client.</summary>
[ApiController]
[ApiVersion("1.0")]
[Route(Routes.RentalApi)]
public class RentalController : ControllerBase
{
    private readonly ILogger<RentalController> _logger;
    private readonly IRentalService _rentalService;

    public RentalController(ILogger<RentalController> logger, IRentalService rentalService)
    {
        _logger = logger;
        _rentalService = rentalService;
    }

    [HttpGet("get/next-order-no")]
    public async Task<ResponseWithData<long>> GetNextOrderNoAsync()
    {
        var response = await _rentalService.GetNextOrderNoAsync();

        return ResponseWithData<long>.Ok(response);
    }

    [HttpPost("create")]
    public async Task<ResponseWithData<RentalResultDataExchange>> CreateRentalAsync([FromBody] RentalRequest request)
    {
        var response = await _rentalService.CreateRentalAsync(request);

        return ResponseWithData<RentalResultDataExchange>.Ok(response, "Оренду оформлено");
    }
}
