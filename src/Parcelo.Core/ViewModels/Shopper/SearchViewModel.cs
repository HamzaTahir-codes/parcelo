using System.Collections.ObjectModel;
using System.Globalization;
using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using Parcelo.Core.Models;
using Parcelo.Core.Services;

namespace Parcelo.Core.ViewModels.Shopper;

/// <summary>
/// S14 results, also used for a category's products (S9) and deals (S16). The query stays in the field.
/// Design: SearchResults.dc.html, NoResults.dc.html.
/// </summary>
public sealed partial class SearchViewModel : ViewModelBase
{
    private const int PageSize = 20;
    private readonly ICatalogService _catalog;
    private readonly INavigator _navigator;
    private SearchRequest _request = new();
    private string? _scopeTitle;
    private bool _loadingMore;
    private bool _starting;

    public SearchViewModel(ICatalogService catalog, INavigator navigator)
    {
        _catalog = catalog;
        _navigator = navigator;
        Title = "Results";
    }

    public static IReadOnlyList<string> SortChoices { get; } = ["Best match", "Price, low to high", "Top rated", "Newest"];

    [ObservableProperty]
    public partial string SearchText { get; set; } = string.Empty;

    /// <summary>"Showing results for" above the query, or null when browsing a category or deals.</summary>
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(HasHeadingPrefix))]
    public partial string? HeadingPrefix { get; set; }

    public bool HasHeadingPrefix => HeadingPrefix is not null;

    [ObservableProperty]
    public partial string Heading { get; set; } = string.Empty;

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(CountText), nameof(IsEmpty), nameof(HasResults))]
    public partial int Total { get; set; }

    public string CountText => Total == 1 ? "1 result" : $"{Total.ToString("N0", CultureInfo.CurrentCulture)} results";

    public bool IsEmpty => !IsLoading && !HasError && Total == 0;

    public bool HasResults => !IsLoading && !HasError && Total > 0;

    [ObservableProperty]
    public partial string EmptyTitle { get; set; } = "Nothing here yet";

    [ObservableProperty]
    public partial int SortIndex { get; set; }

    [ObservableProperty]
    public partial bool IsLoadingMore { get; set; }

    public ObservableCollection<ProductCard> Results { get; } = [];

    /// <summary>Called by the page with the navigation parameters.</summary>
    public async Task StartAsync(SearchRequest request, string? scopeTitle)
    {
        _request = request with { Offset = 0, PageSize = PageSize };
        _scopeTitle = scopeTitle;
        SearchText = request.Query ?? string.Empty;
        _starting = true;
        SortIndex = (int)request.Sort;
        _starting = false;
        UpdateHeading();
        await ReloadAsync();
    }

    partial void OnSortIndexChanged(int value)
    {
        if (_starting || value < 0)
            return;
        _request = _request with { Sort = (SearchSort)value };
        _ = ReloadAsync();
    }

    protected override void OnPropertyChanged(System.ComponentModel.PropertyChangedEventArgs e)
    {
        base.OnPropertyChanged(e);
        if (e.PropertyName is nameof(IsLoading) or nameof(ErrorMessage))
            NotifyStates();
    }

    [RelayCommand]
    private Task SearchAsync()
    {
        var query = SearchText.Trim();
        if (query.Length == 0)
            return Task.CompletedTask;

        // A typed search looks everywhere, not just in the category or deals it started from.
        _request = new SearchRequest(query, Sort: _request.Sort, PageSize: PageSize);
        _scopeTitle = null;
        UpdateHeading();
        return ReloadAsync();
    }

    [RelayCommand]
    private Task RetryAsync() => ReloadAsync();

    [RelayCommand]
    private async Task LoadMoreAsync()
    {
        if (_loadingMore || IsLoading || Results.Count >= Total)
            return;

        _loadingMore = true;
        IsLoadingMore = true;
        try
        {
            var page = await _catalog.SearchAsync(_request with { Offset = Results.Count });
            foreach (var card in page.Items)
                Results.Add(card);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            System.Diagnostics.Debug.WriteLine(ex);
        }
        finally
        {
            IsLoadingMore = false;
            _loadingMore = false;
        }
    }

    [RelayCommand]
    private Task OpenProductAsync(ProductCard? card) =>
        card is null ? Task.CompletedTask : _navigator.GoToProductAsync(card.Id);

    private Task ReloadAsync() => RunLoadAsync(async () =>
    {
        var page = await _catalog.SearchAsync(_request with { Offset = 0 });
        Results.Clear();
        foreach (var card in page.Items)
            Results.Add(card);
        Total = page.Total;
    });

    private void UpdateHeading()
    {
        if (!string.IsNullOrWhiteSpace(_request.Query))
        {
            HeadingPrefix = "Showing results for";
            Heading = _request.Query!;
            EmptyTitle = $"Nothing matches “{_request.Query}”";
        }
        else
        {
            HeadingPrefix = null;
            Heading = _scopeTitle ?? (_request.DealsOnly ? "Deals" : "All products");
            EmptyTitle = "Nothing here yet";
        }
        Title = Heading;
    }

    private void NotifyStates()
    {
        OnPropertyChanged(nameof(IsEmpty));
        OnPropertyChanged(nameof(HasResults));
    }
}
