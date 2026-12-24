using Parcelo.Core.Models;
using Parcelo.Core.Services;
using Parcelo.Features.Shopper;

namespace Parcelo.Services;

/// <summary>Shell navigation. Routes are registered in AppShell; parameters arrive in each page's ApplyQueryAttributes.</summary>
public sealed class ShellNavigator : INavigator
{
    public Task GoToProductAsync(Guid productId) =>
        Shell.Current.GoToAsync(ProductPage.Route, new ShellNavigationQueryParameters { ["id"] = productId });

    public Task GoToResultsAsync(SearchRequest request, string? scopeTitle = null) =>
        Shell.Current.GoToAsync(SearchResultsPage.Route, new ShellNavigationQueryParameters
        {
            ["request"] = request,
            ["scope"] = scopeTitle ?? string.Empty,
        });

    public Task GoBackAsync() => Shell.Current.GoToAsync("..");
}
