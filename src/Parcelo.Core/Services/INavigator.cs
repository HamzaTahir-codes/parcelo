using Parcelo.Core.Models;

namespace Parcelo.Core.Services;

/// <summary>Moving between screens, so view models don't depend on Shell.</summary>
public interface INavigator
{
    Task GoToProductAsync(Guid productId);

    /// <summary>The results screen. <paramref name="scopeTitle"/> names a category or "Deals" when there's no query.</summary>
    Task GoToResultsAsync(SearchRequest request, string? scopeTitle = null);

    Task GoBackAsync();
}
