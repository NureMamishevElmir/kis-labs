namespace Service.Models;

/// <summary>Result of cinema_pkg.less_than_avg (+ average price for context).</summary>
public class LessThanAvgDataExchange
{
    public int Count { get; set; }

    public decimal AveragePrice { get; set; }
}
