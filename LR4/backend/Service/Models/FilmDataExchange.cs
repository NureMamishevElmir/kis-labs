namespace Service.Models;

public class FilmDataExchange
{
    public int Id { get; set; }

    public int GenreId { get; set; }

    public string? GenreName { get; set; }

    public string Title { get; set; } = string.Empty;

    public decimal Price { get; set; }

    public int Licenses { get; set; }

    public string? Studio { get; set; }

    public string? Description { get; set; }

    public string? Year { get; set; }

    public string? Director { get; set; }

    public string? Imdb { get; set; }

    public string? Quality { get; set; }

    public int RentalsCount { get; set; }

    public int RentedQuantity { get; set; }
}
