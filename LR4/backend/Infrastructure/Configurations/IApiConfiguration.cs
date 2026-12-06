namespace Infrastructure.Configurations;

public interface IApiConfiguration
{
    bool DisableSwagger { get; set; }

    /// <summary>Demo/test mode: CINEMA_PKG procedure calls run in a transaction that is rolled back.</summary>
    bool RollbackWrites { get; set; }

    string[] CorsOrigins { get; set; }
}
