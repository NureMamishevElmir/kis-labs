using Asp.Versioning;
using Contracts.Http.Response;
using Microsoft.AspNetCore.Mvc;
using Service.Models;
using Service.Services.Interfaces;
using Web.Api.Constants;

namespace Web.Api.Controllers;

/// <summary>Lab point 3: functions cinema_pkg.genre_studios, LESS_THAN_AVG, COUNT_FILMS.</summary>
[ApiController]
[ApiVersion("1.0")]
[Route(Routes.AnalyticsApi)]
public class AnalyticsController : ControllerBase
{
    private readonly ILogger<AnalyticsController> _logger;
    private readonly IAnalyticsService _analyticsService;

    public AnalyticsController(ILogger<AnalyticsController> logger, IAnalyticsService analyticsService)
    {
        _logger = logger;
        _analyticsService = analyticsService;
    }

    [HttpGet("get/genre-studios")]
    public async Task<ResponseWithData<GenreStudiosDataExchange>> GetGenreStudiosAsync([FromQuery] string genre)
    {
        var response = await _analyticsService.GetGenreStudiosAsync(genre);

        return ResponseWithData<GenreStudiosDataExchange>.Ok(response);
    }

    [HttpGet("get/less-than-avg")]
    public async Task<ResponseWithData<LessThanAvgDataExchange>> GetLessThanAvgAsync()
    {
        var response = await _analyticsService.GetLessThanAvgAsync();

        return ResponseWithData<LessThanAvgDataExchange>.Ok(response);
    }

    [HttpGet("get/count-films")]
    public async Task<ResponseWithData<CountFilmsDataExchange>> CountFilmsAsync([FromQuery] decimal price)
    {
        var response = await _analyticsService.CountFilmsAsync(price);

        return ResponseWithData<CountFilmsDataExchange>.Ok(response);
    }
}
