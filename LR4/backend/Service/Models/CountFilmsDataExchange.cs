namespace Service.Models;

/// <summary>Результат cinema_pkg.count_films(p_price) і відповідні фільми зі звичайного SELECT для перевірки.</summary>
public class CountFilmsDataExchange
{
    public decimal Price { get; set; }

    public int Count { get; set; }

    public List<FilmDataExchange> Films { get; set; } = [];
}
