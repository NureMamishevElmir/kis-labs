namespace Service.Models;

public class RentalDataExchange
{
    public int Id { get; set; }

    public long OrderNo { get; set; }

    public int FilmId { get; set; }

    public DateTime RentDate { get; set; }

    public int Quantity { get; set; }

    public decimal FilmPrice { get; set; }

    public decimal Total { get; set; }
}
