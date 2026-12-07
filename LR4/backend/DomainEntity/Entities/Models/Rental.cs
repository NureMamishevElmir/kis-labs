namespace DomainEntity.Entities.Models;

/// <summary>Таблиця RENTALS (і ціна фільму з JOIN FILMS).</summary>
public class Rental
{
    public int Id { get; set; }

    public long OrderNo { get; set; }

    public int FilmId { get; set; }

    public DateTime RentDate { get; set; }

    public int Quantity { get; set; }

    public decimal FilmPrice { get; set; }
}
