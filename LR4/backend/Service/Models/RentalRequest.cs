using System.ComponentModel.DataAnnotations;

namespace Service.Models;

/// <summary>Parameters of cinema_pkg.ins_rental.</summary>
public class RentalRequest
{
    [Range(1, 9_999_999_999, ErrorMessage = "Номер замовлення має бути додатним")]
    public long OrderNo { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Оберіть фільм")]
    public int FilmId { get; set; }

    [Range(1, 100_000, ErrorMessage = "Кількість — від 1")]
    public int Quantity { get; set; } = 1;

    /// <summary>NULL → DEFAULT SYSDATE in the procedure.</summary>
    public DateTime? RentDate { get; set; }
}
