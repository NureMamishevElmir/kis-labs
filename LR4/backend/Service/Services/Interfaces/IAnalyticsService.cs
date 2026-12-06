using Service.Models;

namespace Service.Services.Interfaces;

public interface IAnalyticsService
{
    Task<GenreStudiosDataExchange> GetGenreStudiosAsync(string genre);

    Task<LessThanAvgDataExchange> GetLessThanAvgAsync();

    Task<CountFilmsDataExchange> CountFilmsAsync(decimal price);
}
