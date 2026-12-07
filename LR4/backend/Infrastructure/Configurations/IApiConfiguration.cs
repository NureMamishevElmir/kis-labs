namespace Infrastructure.Configurations;

public interface IApiConfiguration
{
    bool DisableSwagger { get; set; }

    /// <summary>Демонстраційний режим: виклики процедур CINEMA_PKG виконуються в транзакції, яку відкочують.</summary>
    bool RollbackWrites { get; set; }

    string[] CorsOrigins { get; set; }
}
