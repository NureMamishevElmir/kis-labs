using System.ComponentModel.DataAnnotations;

namespace Service.Models;

/// <summary>Parameters of cinema_pkg.change_price: new price = price - Delta.</summary>
public class PriceChangeRequest
{
    [Range(1, int.MaxValue, ErrorMessage = "Оберіть фільм")]
    public int FilmId { get; set; }

    public decimal Delta { get; set; }
}
