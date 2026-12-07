using Asp.Versioning;
using Contracts.Http.Response;
using Microsoft.AspNetCore.Mvc;
using Service.Models;
using Service.Services.Interfaces;
using Web.Api.Constants;

namespace Web.Api.Controllers;

/// <summary>Вимога 2: збережена процедура cinema_pkg.ins_rental з параметрами від клієнта.</summary>
[ApiController]
[ApiVersion("1.0")]
[Route(Routes.RentalApi)]
public class RentalController : ControllerBase
{
    private readonly IRentalService _rentalService;

    public RentalController(IRentalService rentalService)
    {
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
