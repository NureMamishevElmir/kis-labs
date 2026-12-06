using Infrastructure.Configurations;
using Infrastructure.Factories;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;

namespace Infrastructure.DI;

public static class DIRegister
{
    public static void ConfigureInfrastructureDI(this IServiceCollection services, IConfiguration configuration)
    {
        services.Configure<ApiConfiguration>(configuration.GetSection(nameof(ApiConfiguration)));
        services.AddSingleton<IApiConfiguration>(sp => sp.GetRequiredService<IOptions<ApiConfiguration>>().Value);

        services.AddSingleton<INpgsqlConnectionFactory, NpgsqlConnectionFactory>();
    }
}
