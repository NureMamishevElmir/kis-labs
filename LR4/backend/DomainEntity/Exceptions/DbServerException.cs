namespace DomainEntity.Exceptions;

/// <summary>
/// User-defined exception raised on the DB server side (RAISE EXCEPTION … USING ERRCODE 'E2xxx'),
/// translated from PostgresException by the repository layer.
/// </summary>
public class DbServerException : Exception
{
    public string SqlState { get; }

    public int Code => DbErrorCodes.ToNumber(SqlState);

    public string ServerMessage { get; }

    public string? ExceptionName { get; }

    public string Title { get; }

    public string? Hint { get; }

    public DbServerException(string sqlState, string serverMessage, Exception? innerException = null)
        : base($"{sqlState}: {serverMessage}", innerException)
    {
        SqlState = sqlState;
        ServerMessage = serverMessage;

        if (DbErrorCodes.Descriptions.TryGetValue(sqlState, out var description))
        {
            ExceptionName = description.Name;
            Title = description.Title;
            Hint = description.Hint;
        }
        else
        {
            Title = "Помилка бізнес-логіки сервера";
        }
    }
}
