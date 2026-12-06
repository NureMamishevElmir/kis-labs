namespace DomainEntity.Entities.Models;

/// <summary>Table FILMS (+ fields read from the JSON column extra_info via JSON_VALUE).</summary>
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

    // extra_info JSON
    public string? Year { get; set; }

    public string? Director { get; set; }

    public string? Imdb { get; set; }

    public string? Quality { get; set; }

    // aggregates from RENTALS
    public int RentalsCount { get; set; }

    public int RentedQuantity { get; set; }
}
