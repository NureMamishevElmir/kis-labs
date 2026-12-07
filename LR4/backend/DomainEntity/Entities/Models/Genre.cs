namespace DomainEntity.Entities.Models;

/// <summary>Таблиця GENRES.</summary>
public class Genre
{
    public int Id { get; set; }

    public required string Name { get; set; }

    public string? Info { get; set; }

    /// <summary>COUNT(films) з LEFT JOIN FILMS.</summary>
    public int FilmsCount { get; set; }
}
