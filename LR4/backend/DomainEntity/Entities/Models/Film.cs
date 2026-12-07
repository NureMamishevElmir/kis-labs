namespace DomainEntity.Entities.Models;

/// <summary>Таблиця FILMS (і поля з JSON-стовпця extra_info).</summary>
public class Film
{
    public int Id { get; set; }

    public int GenreId { get; set; }

    public string? GenreName { get; set; }

    public required string Title { get; set; }

    public decimal Price { get; set; }

    public int Licenses { get; set; }

    public string? Studio { get; set; }

    public string? Description { get; set; }

    // поля JSON extra_info
    public string? Year { get; set; }

    public string? Director { get; set; }

    public string? Imdb { get; set; }

    public string? Quality { get; set; }

    // агрегати з RENTALS
    public int RentalsCount { get; set; }

    public int RentedQuantity { get; set; }
}
