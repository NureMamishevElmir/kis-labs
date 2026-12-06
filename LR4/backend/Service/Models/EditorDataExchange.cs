namespace Service.Models;

public class EditorDataExchange
{
    public int Id { get; set; }

    public string FullName { get; set; } = string.Empty;

    public string? Email { get; set; }

    public int GenreId { get; set; }

    public string? Information { get; set; }
}
