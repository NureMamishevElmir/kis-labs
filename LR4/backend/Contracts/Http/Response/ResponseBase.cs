namespace Contracts.Http.Response;

/// <summary>
/// Local copy of WY.Contracts.Http ResponseBase (the WY nuget is not available for this project).
/// </summary>
public class ResponseBase
{
    public string? InfoMessage { get; set; }

    public bool IsSuccess { get; set; } = true;

    /// <summary>Error code: numeric part of the SQLSTATE (2021 for E2021) or HTTP status for non-DB errors.</summary>
    public int? ErrorCode { get; set; }
}
