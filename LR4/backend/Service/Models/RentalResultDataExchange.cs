namespace Service.Models;

public class RentalResultDataExchange
{
    public long OrderNo { get; set; }

    public int FilmId { get; set; }

    public string FilmTitle { get; set; } = string.Empty;

    public int Quantity { get; set; }

    public int LicensesBefore { get; set; }

    public int LicensesAfter { get; set; }

    /// <summary>True when ApiConfiguration:RollbackWrites is on and the change was rolled back.</summary>
    public bool RolledBack { get; set; }
}
