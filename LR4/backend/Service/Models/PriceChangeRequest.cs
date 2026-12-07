using System.ComponentModel.DataAnnotations;

namespace Service.Models;

/// <summary>Параметри cinema_pkg.change_price: нова ціна = ціна - Delta.</summary>
public class PriceChangeRequest
{
    [Range(1, int.MaxValue, ErrorMessage = "Оберіть фільм")]
    public int FilmId { get; set; }

    public decimal Delta { get; set; }
}
