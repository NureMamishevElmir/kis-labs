namespace Service.Models;

public class PriceChangeResultDataExchange
{
    public int FilmId { get; set; }

    public string FilmTitle { get; set; } = string.Empty;

    public decimal OldPrice { get; set; }

    public decimal NewPrice { get; set; }

    public bool RolledBack { get; set; }
}
