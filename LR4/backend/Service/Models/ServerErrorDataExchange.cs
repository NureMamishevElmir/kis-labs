namespace Service.Models;

/// <summary>Error details returned in ResponseWithData.Data when a request fails.</summary>
public class ServerErrorDataExchange
{
    /// <summary>Numeric part of the SQLSTATE (2021 for E2021) or HTTP status code for other errors.</summary>
    public int Code { get; set; }

    /// <summary>PostgreSQL SQLSTATE ("E2021") for DB errors, null otherwise.</summary>
    public string? SqlState { get; set; }

    /// <summary>"server-exception" (user-defined, SQLSTATE E2xxx), "database", "validation" or "internal".</summary>
    public string Kind { get; set; } = string.Empty;

    public string Message { get; set; } = string.Empty;

    public string? Title { get; set; }

    public string? Hint { get; set; }

    public string? ExceptionName { get; set; }
}
