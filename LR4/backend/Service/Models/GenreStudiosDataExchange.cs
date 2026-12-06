namespace Service.Models;

/// <summary>Result of cinema_pkg.genre_studios(p_genre).</summary>
public class GenreStudiosDataExchange
{
    public string Genre { get; set; } = string.Empty;

    /// <summary>Raw VARCHAR2 returned by the function (NULL when the genre has no films).</summary>
    public string? Studios { get; set; }

    public List<string> StudioList { get; set; } = [];
}
