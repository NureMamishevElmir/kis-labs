namespace Service.Models;

/// <summary>Result of cinema_pkg.count_films(p_price) + the matching films from a plain SELECT for checking.</summary>
public class CountFilmsDataExchange
{
    public decimal Price { get; set; }

    public int Count { get; set; }

    public List<FilmDataExchange> Films { get; set; } = [];
}
