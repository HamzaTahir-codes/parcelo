using System.Collections.ObjectModel;
using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using Parcelo.Core.Models;
using Parcelo.Core.Services;

namespace Parcelo.Core.ViewModels.Shopper;

/// <summary>S8 home feed: search, the deals strip, category shortcuts and picks. Design: Main.dc.html.</summary>
public sealed partial class HomeViewModel : ViewModelBase
{
    private readonly ICatalogService _catalog;
    private readonly INavigator _navigator;
    private bool _loaded;

    public HomeViewModel(ICatalogService catalog, INavigator navigator)
    {
        _catalog = catalog;
        _navigator = navigator;
        Title = "Home";
    }

    [ObservableProperty]
    public partial string SearchText { get; set; } = string.Empty;

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(HasDeals))]
    public partial DealsStrip? Deals { get; set; }

    public bool HasDeals => Deals is not null;

    public ObservableCollection<Category> Shortcuts { get; } = [];

    public ObservableCollection<ProductCard> Picked { get; } = [];

    [ObservableProperty]
    public partial bool IsEmpty { get; set; }

    [ObservableProperty]
    public partial bool HasShortcuts { get; set; }

    [RelayCommand]
    private async Task AppearingAsync()
    {
        if (_loaded)
            return;
        _loaded = await RunLoadAsync(LoadAsync);
    }

    [RelayCommand]
    private async Task RefreshAsync()
    {
        IsBusy = true;
        _loaded = await RunLoadAsync(LoadAsync, showPlaceholders: !_loaded);
        IsBusy = false;
    }

    private async Task LoadAsync()
    {
        var feed = await _catalog.GetHomeAsync();
        Deals = feed.Deals;
        Replace(Shortcuts, feed.Shortcuts);
        Replace(Picked, feed.Picked);
        IsEmpty = feed.Picked.Count == 0;
        HasShortcuts = feed.Shortcuts.Count > 0;
    }

    [RelayCommand]
    private Task SearchAsync()
    {
        var query = SearchText.Trim();
        return query.Length == 0 ? Task.CompletedTask : _navigator.GoToResultsAsync(new SearchRequest(query));
    }

    [RelayCommand]
    private Task OpenProductAsync(ProductCard? card) =>
        card is null ? Task.CompletedTask : _navigator.GoToProductAsync(card.Id);

    [RelayCommand]
    private Task OpenCategoryAsync(Category? category) =>
        category is null ? Task.CompletedTask
            : _navigator.GoToResultsAsync(new SearchRequest(CategoryId: category.Id), category.Name);

    [RelayCommand]
    private Task OpenDealsAsync() => _navigator.GoToResultsAsync(new SearchRequest(DealsOnly: true), "Deals");

    [RelayCommand]
    private Task SeeAllAsync() => _navigator.GoToResultsAsync(new SearchRequest(), "Picked for you");

    private static void Replace<T>(ObservableCollection<T> target, IEnumerable<T> items)
    {
        target.Clear();
        foreach (var item in items)
            target.Add(item);
    }
}
