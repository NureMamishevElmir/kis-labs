using DomainEntity.Entities.Models;

namespace Repository.Repositories.Interfaces;

public interface IEditorRepository
{
    Task<List<Editor>> GetByGenreAsync(int genreId);
}
