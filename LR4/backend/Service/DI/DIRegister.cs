using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Service.Services;
using Service.Services.Interfaces;

namespace Service.DI;

public static class DIRegister
{
    public static IServiceCollection ConfigureServiceDI(this IServiceCollection services, IConfiguration configuration)
    {
        return services
            .AddMicroservices();
    }

    #region Private_Methods

    private static IServiceCollection AddMicroservices(this IServiceCollection services)
    {
        services.AddTransient<ICatalogService, CatalogService>();
        services.AddTransient<IRentalService, RentalService>();
        services.AddTransient<IAnalyticsService, AnalyticsService>();
        services.AddTransient<IPriceService, PriceService>();

        return services;
    }

    #endregion
}
