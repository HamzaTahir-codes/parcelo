using Parcelo.Core.Models;
using Parcelo.Core.ViewModels.Shopper;

namespace Parcelo.Features.Shopper;

public partial class SearchResultsPage : ContentPage, IQueryAttributable
{
    public const string Route = "results";

    private readonly SearchViewModel _viewModel;

    public SearchResultsPage(SearchViewModel viewModel)
    {
        InitializeComponent();
        BindingContext = _viewModel = viewModel;
    }

    public void ApplyQueryAttributes(IDictionary<string, object> query)
    {
        var request = query.TryGetValue("request", out var r) && r is SearchRequest given ? given : new SearchRequest();
        var scope = query.TryGetValue("scope", out var s) && s is string { Length: > 0 } title ? title : null;
        _ = _viewModel.StartAsync(request, scope);
    }

    private async void OnProductTapped(object? sender, TappedEventArgs e)
    {
        if (e.Parameter is ProductCard card)
            await _viewModel.OpenProductCommand.ExecuteAsync(card);
    }
}
