namespace Contracts.Http.Response;

/// <summary>
/// Базова частина відповіді API: ознака успіху, повідомлення і код помилки.
/// </summary>
public class ResponseBase
{
    public string? InfoMessage { get; set; }

    public bool IsSuccess { get; set; } = true;

    /// <summary>Код помилки: числова частина SQLSTATE (2021 для E2021) або HTTP-статус для інших помилок.</summary>
    public int? ErrorCode { get; set; }
}
