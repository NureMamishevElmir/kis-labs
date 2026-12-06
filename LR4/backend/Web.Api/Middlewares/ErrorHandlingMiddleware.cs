using Contracts.Http.Response;
using DomainEntity.Exceptions;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using Npgsql;
using Service.Models;

namespace Web.Api.Middlewares;

/// <summary>
/// Lab point 4 (client side of the server exception):
/// user-defined PostgreSQL errors (SQLSTATE class E2, RAISE EXCEPTION … USING ERRCODE) → HTTP 400
/// ResponseWithData error { code, sqlState, message }; other PostgreSQL errors → HTTP 500 "database";
/// anything else → HTTP 500 "internal".
/// </summary>
public class ErrorHandlingMiddleware
{
    private static readonly JsonSerializerSettings JsonSettings = new()
    {
        ContractResolver = new CamelCasePropertyNamesContractResolver()
    };

    private readonly RequestDelegate _next;
    private readonly ILogger<ErrorHandlingMiddleware> _logger;

    public ErrorHandlingMiddleware(RequestDelegate next, ILogger<ErrorHandlingMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (DbServerException exception)
        {
            _logger.LogWarning("Server exception {SqlState}: {Message}", exception.SqlState, exception.ServerMessage);

            await WriteErrorAsync(context, StatusCodes.Status400BadRequest, new ServerErrorDataExchange
            {
                Code = exception.Code,
                SqlState = exception.SqlState,
                Kind = "server-exception",
                Message = exception.ServerMessage,
                Title = exception.Title,
                Hint = exception.Hint,
                ExceptionName = exception.ExceptionName
            });
        }
        catch (NpgsqlException exception)
        {
            var sqlState = (exception as PostgresException)?.SqlState ?? exception.SqlState;
            _logger.LogError(exception, "PostgreSQL error {SqlState}", sqlState);

            await WriteErrorAsync(context, StatusCodes.Status500InternalServerError, new ServerErrorDataExchange
            {
                Code = StatusCodes.Status500InternalServerError,
                SqlState = sqlState,
                Kind = "database",
                Message = (exception as PostgresException)?.MessageText ?? exception.Message,
                Title = "Системна помилка СУБД",
                Hint = "Перевірте, що контейнер PostgreSQL запущено і рядок підключення правильний."
            });
        }
        catch (Exception exception)
        {
            _logger.LogError(exception, "Unhandled exception");

            await WriteErrorAsync(context, StatusCodes.Status500InternalServerError, new ServerErrorDataExchange
            {
                Code = StatusCodes.Status500InternalServerError,
                Kind = "internal",
                Message = exception.Message,
                Title = "Внутрішня помилка сервера"
            });
        }
    }

    private static async Task WriteErrorAsync(HttpContext context, int statusCode, ServerErrorDataExchange error)
    {
        if (context.Response.HasStarted)
        {
            return;
        }

        context.Response.Clear();
        context.Response.StatusCode = statusCode;
        context.Response.ContentType = "application/json; charset=utf-8";

        var response = ResponseWithData<ServerErrorDataExchange>.Error(error.Code, error.Message, error);

        await context.Response.WriteAsync(JsonConvert.SerializeObject(response, JsonSettings));
    }
}
