using Asp.Versioning;
using Contracts.Http.Response;
using Microsoft.AspNetCore.Mvc;
using Service.Models;
using Service.Services.Interfaces;
using Web.Api.Constants;

namespace Web.Api.Controllers;

/// <summary>Lab point 1: related tables GENRES → FILMS → RENTALS, EDITORS of a genre.</summary>
[ApiController]
[ApiVersion("1.0")]
[Route(Routes.CatalogApi)]
public class CatalogController : ControllerBase
{
    private readonly ILogger<CatalogController> _logger;
    private readonly ICatalogService _catalogService;

    public CatalogController(ILogger<CatalogController> logger, ICatalogService catalogService)
    {
        _logger = logger;
        _catalogService = catalogService;
    }

    [HttpGet("get/genres")]
    public async Task<ResponseWithData<List<GenreDataExchange>>> GetGenresAsync()
    {
        var response = await _catalogService.GetGenresAsync();

        return ResponseWithData<List<GenreDataExchange>>.Ok(response);
    }

    [HttpGet("get/films")]
    public async Task<ResponseWithData<List<FilmDataExchange>>> GetFilmsAsync()
    {
        var response = await _catalogService.GetFilmsAsync();

        return ResponseWithData<List<FilmDataExchange>>.Ok(response);
    }

    [HttpGet("get/films-by-genre")]
    public async Task<ResponseWithData<List<FilmDataExchange>>> GetFilmsByGenreAsync([FromQuery] int genreId)
    {
        var response = await _catalogService.GetFilmsByGenreAsync(genreId);

        return ResponseWithData<List<FilmDataExchange>>.Ok(response);
    }

    [HttpGet("get/rentals-by-film")]
    public async Task<ResponseWithData<List<RentalDataExchange>>> GetRentalsByFilmAsync([FromQuery] int filmId)
    {
        var response = await _catalogService.GetRentalsByFilmAsync(filmId);

        return ResponseWithData<List<RentalDataExchange>>.Ok(response);
    }

    [HttpGet("get/editors-by-genre")]
    public async Task<ResponseWithData<List<EditorDataExchange>>> GetEditorsByGenreAsync([FromQuery] int genreId)
    {
        var response = await _catalogService.GetEditorsByGenreAsync(genreId);

        return ResponseWithData<List<EditorDataExchange>>.Ok(response);
    }
}
