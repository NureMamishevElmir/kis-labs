namespace Service.Models;

/// <summary>Результат cinema_pkg.less_than_avg (і середня ціна для порівняння).</summary>
public class LessThanAvgDataExchange
{
    public int Count { get; set; }

    public decimal AveragePrice { get; set; }
}
