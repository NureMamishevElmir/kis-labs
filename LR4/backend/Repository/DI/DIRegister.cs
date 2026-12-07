using Microsoft.Extensions.DependencyInjection;
using Repository.Repositories;
using Repository.Repositories.Interfaces;

namespace Repository.DI;

public static class DIRegister
{
    public static void ConfigureRepositoryDI(this IServiceCollection services)
    {
        // PostgreSQL
        services.AddScoped<IGenreRepository, GenreRepository>();
        services.AddScoped<IFilmRepository, FilmRepository>();
        services.AddScoped<IRentalRepository, RentalRepository>();
        services.AddScoped<IEditorRepository, EditorRepository>();
    }
}
