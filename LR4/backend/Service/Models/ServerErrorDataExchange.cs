namespace Service.Models;

/// <summary>Деталі помилки, які повертаються в ResponseWithData.Data, якщо запит не виконано.</summary>
public class ServerErrorDataExchange
{
    /// <summary>Числова частина SQLSTATE (2021 для E2021) або HTTP-статус для інших помилок.</summary>
    public int Code { get; set; }

    /// <summary>SQLSTATE PostgreSQL ("E2021") для помилок СУБД, інакше null.</summary>
    public string? SqlState { get; set; }

    /// <summary>"server-exception" (користувацьке, SQLSTATE E2xxx), "database", "validation" або "internal".</summary>
    public string Kind { get; set; } = string.Empty;

    public string Message { get; set; } = string.Empty;

    public string? Title { get; set; }

    public string? Hint { get; set; }

    public string? ExceptionName { get; set; }
}
