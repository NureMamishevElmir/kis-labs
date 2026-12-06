namespace Contracts.Http.Response;

/// <summary>
/// Local copy of WY.Contracts.Http ResponseWithData&lt;T&gt;: { data, infoMessage, isSuccess, errorCode }.
/// </summary>
public class ResponseWithData<T> : ResponseBase
{
    public T? Data { get; set; }

    public static ResponseWithData<T> Ok(T data, string infoMessage = "Ok")
    {
        return new ResponseWithData<T>
        {
            Data = data,
            InfoMessage = infoMessage,
            IsSuccess = true
        };
    }

    public static ResponseWithData<T> Error(int code, string message, T? data = default)
    {
        return new ResponseWithData<T>
        {
            Data = data,
            InfoMessage = message,
            IsSuccess = false,
            ErrorCode = code
        };
    }
}
