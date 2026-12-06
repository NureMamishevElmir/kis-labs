namespace Infrastructure.Configurations;

public class ApiConfiguration : IApiConfiguration
{
    public bool DisableSwagger { get; set; }

    public bool RollbackWrites { get; set; }

    public string[] CorsOrigins { get; set; } = [];
}
