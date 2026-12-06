using Asp.Versioning;
using Contracts.Http.Response;
using Infrastructure.Configurations;
using Infrastructure.DI;
using Microsoft.AspNetCore.Mvc;
using Microsoft.OpenApi.Models;
using Newtonsoft.Json;
using Repository.DI;
using Service.DI;
using Service.Models;
using Web.Api.Middlewares;
using ILogger = NLog.ILogger;

namespace Web.Api.Extensions;

public static class WebApplicationBuilderExtensions
{
    private const string CorsPolicyName = "AllowFrontend";

    public static void ConfigureAppConfiguration(this WebApplicationBuilder builder, IWebHostEnvironment env, ILogger logger)
    {
        builder.Configuration
            .SetBasePath(env.ContentRootPath)
            .AddJsonFile("appsettings.json", optional: false, reloadOnChange: true)
            .AddJsonFile($"appsettings.{env.EnvironmentName}.json", optional: true, reloadOnChange: true)
            .AddEnvironmentVariables();

        logger.Info($"Env: {env.EnvironmentName} Running App...");
    }

    public static void ConfigureServices(this WebApplicationBuilder builder)
    {
        var services = builder.Services;
        var configuration = builder.Configuration;

        services.AddApiVersioning(options =>
        {
            options.DefaultApiVersion = new ApiVersion(1);
            options.ApiVersionReader = ApiVersionReader.Combine(new UrlSegmentApiVersionReader());
            options.ReportApiVersions = true;
        }).AddApiExplorer(options =>
        {
            options.GroupNameFormat = "'v'V";
            options.SubstituteApiVersionInUrl = true;
        });

        services.ConfigureInfrastructureDI(configuration);
        services.ConfigureServiceDI(configuration);
        services.ConfigureRepositoryDI();

        services.AddSwaggerGen(swagger =>
        {
            swagger.SwaggerDoc("v1", new OpenApiInfo { Title = "Cinema Service", Version = "v1" });
        }).AddSwaggerGenNewtonsoftSupport();

        var corsOrigins = configuration.GetSection($"{nameof(ApiConfiguration)}:{nameof(ApiConfiguration.CorsOrigins)}").Get<string[]>() ?? [];
        services.AddCors(options =>
        {
            options.AddPolicy(CorsPolicyName, policy =>
            {
                policy.WithOrigins(corsOrigins)
                      .AllowAnyHeader()
                      .AllowAnyMethod();
            });
        });

        services.AddControllers()
            .AddNewtonsoftJson(options =>
                options.SerializerSettings.ReferenceLoopHandling = ReferenceLoopHandling.Ignore)
            .ConfigureApiBehaviorOptions(options =>
            {
                // Validation errors in the same ResponseWithData shape as everything else.
                options.InvalidModelStateResponseFactory = context =>
                {
                    var message = string.Join("; ", context.ModelState.Values
                        .SelectMany(value => value.Errors)
                        .Select(error => string.IsNullOrEmpty(error.ErrorMessage) ? "Некоректне значення" : error.ErrorMessage));

                    var error = new ServerErrorDataExchange
                    {
                        Code = StatusCodes.Status400BadRequest,
                        Kind = "validation",
                        Message = message,
                        Title = "Некоректні дані запиту"
                    };

                    return new BadRequestObjectResult(ResponseWithData<ServerErrorDataExchange>.Error(error.Code, message, error));
                };
            });
    }

    public static void ConfigurePipeline(this WebApplication app)
    {
        var apiConfig = app.Services.GetRequiredService<IApiConfiguration>();

        app.UseMiddleware<ErrorHandlingMiddleware>();

        app.UseCors(CorsPolicyName);
        app.UseRouting();

        app.MapControllers();

        if (!apiConfig.DisableSwagger)
        {
            app.UseSwagger();
            app.UseSwaggerUI(c =>
            {
                c.SwaggerEndpoint("/swagger/v1/swagger.json", "Cinema Service");
            });
        }
    }
}
