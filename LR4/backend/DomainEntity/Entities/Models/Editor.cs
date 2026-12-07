namespace DomainEntity.Entities.Models;

/// <summary>Таблиця EDITORS.</summary>
public class Editor
{
    public int Id { get; set; }

    public required string FullName { get; set; }

    public string? Email { get; set; }

    public int GenreId { get; set; }

    public string? Information { get; set; }
}
