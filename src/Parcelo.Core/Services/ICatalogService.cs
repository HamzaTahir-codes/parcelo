using Parcelo.Core.Models;

namespace Parcelo.Core.Services;

/// <summary>Browsing: home feed, categories, search and product pages. Read only.</summary>
public interface ICatalogService
{
    Task<HomeFeed> GetHomeAsync(CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Category>> GetCategoriesAsync(CancellationToken cancellationToken = default);

    Task<SearchResult> SearchAsync(SearchRequest request, CancellationToken cancellationToken = default);

    /// <summary>Null when the product doesn't exist or isn't live.</summary>
    Task<ProductDetail?> GetProductAsync(Guid productId, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<ProductCard>> GetSimilarAsync(Guid productId, CancellationToken cancellationToken = default);

    /// <summary>S29. Needs a session (a guest one is fine).</summary>
    Task ReportListingAsync(Guid productId, string reason, CancellationToken cancellationToken = default);
}
