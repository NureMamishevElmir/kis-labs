using DomainEntity.Entities.Models;
using Service.Models;

namespace Service.Mapping;

/// <summary>
/// Entity → DataExchange mapping (hand-written instead of AutoMapper:
/// AutoMapper 15.x has open security advisories and 16.x requires .NET 10 packages).
/// </summary>
public static class DataExchangeMapper
{
    public static GenreDataExchange ToDataExchange(this Genre genre) => new()
    {
        Id = genre.Id,
        Name = genre.Name,
        Info = genre.Info,
        FilmsCount = genre.FilmsCount
    };

    public static FilmDataExchange ToDataExchange(this Film film) => new()
    {
        Id = film.Id,
        GenreId = film.GenreId,
        GenreName = film.GenreName,
        Title = film.Title,
        Price = film.Price,
        Licenses = film.Licenses,
        Studio = film.Studio,
        Description = film.Description,
        Year = film.Year,
        Director = film.Director,
        Imdb = film.Imdb,
        Quality = film.Quality,
        RentalsCount = film.RentalsCount,
        RentedQuantity = film.RentedQuantity
    };

    public static RentalDataExchange ToDataExchange(this Rental rental) => new()
    {
        Id = rental.Id,
        OrderNo = rental.OrderNo,
        FilmId = rental.FilmId,
        RentDate = rental.RentDate,
        Quantity = rental.Quantity,
        FilmPrice = rental.FilmPrice,
        Total = rental.FilmPrice * rental.Quantity
    };

    public static EditorDataExchange ToDataExchange(this Editor editor) => new()
    {
        Id = editor.Id,
        FullName = editor.FullName,
        Email = editor.Email,
        GenreId = editor.GenreId,
        Information = editor.Information
    };
}
