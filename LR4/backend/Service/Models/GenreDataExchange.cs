namespace Service.Models;

public class GenreDataExchange
{
    public int Id { get; set; }

    public string Name { get; set; } = string.Empty;

    public string? Info { get; set; }

    public int FilmsCount { get; set; }
}
