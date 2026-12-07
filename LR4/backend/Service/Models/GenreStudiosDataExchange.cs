namespace Service.Models;

/// <summary>Результат cinema_pkg.genre_studios(p_genre).</summary>
public class GenreStudiosDataExchange
{
    public string Genre { get; set; } = string.Empty;

    /// <summary>Рядок, який повернула функція (NULL, якщо в жанрі немає фільмів).</summary>
    public string? Studios { get; set; }

    public List<string> StudioList { get; set; } = [];
}
