using System.Collections.ObjectModel;
using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using Parcelo.Core.Models;
using Parcelo.Core.Services;

namespace Parcelo.Core.ViewModels.Shopper;

/// <summary>S9: top-level categories down the side, the chosen one's sub-categories beside them. Design: Categories.dc.html.</summary>
public sealed partial class CategoriesViewModel : ViewModelBase
{
    private readonly ICatalogService _catalog;
    private readonly INavigator _navigator;
    private IReadOnlyList<Category> _all = [];
    private bool _loaded;

    public CategoriesViewModel(ICatalogService catalog, INavigator navigator)
    {
        _catalog = catalog;
        _navigator = navigator;
        Title = "Categories";
    }

    [ObservableProperty]
    public partial string SearchText { get; set; } = string.Empty;

    public ObservableCollection<CategoryChoice> TopLevel { get; } = [];

    public ObservableCollection<Category> Children { get; } = [];

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(SelectedName), nameof(HasChildren))]
    public partial CategoryChoice? Selected { get; set; }

    public string SelectedName => Selected?.Category.Name ?? string.Empty;

    public bool HasChildren => Children.Count > 0;

    [RelayCommand]
    private async Task AppearingAsync()
    {
        if (_loaded)
            return;
        _loaded = await RunLoadAsync(LoadAsync);
    }

    [RelayCommand]
    private async Task RetryAsync() => _loaded = await RunLoadAsync(LoadAsync);

    private async Task LoadAsync()
    {
        _all = await _catalog.GetCategoriesAsync();
        TopLevel.Clear();
        foreach (var category in _all.Where(c => c.ParentId is null).OrderBy(c => c.Position).ThenBy(c => c.Name))
            TopLevel.Add(new CategoryChoice(category));
        Select(TopLevel.FirstOrDefault());
    }

    [RelayCommand]
    private void Select(CategoryChoice? choice)
    {
        foreach (var item in TopLevel)
            item.IsSelected = ReferenceEquals(item, choice);

        Children.Clear();
        if (choice is not null)
        {
            foreach (var child in _all.Where(c => c.ParentId == choice.Category.Id).OrderBy(c => c.Position).ThenBy(c => c.Name))
                Children.Add(child);
        }

        Selected = choice;
        OnPropertyChanged(nameof(HasChildren));
    }

    [RelayCommand]
    private Task OpenCategoryAsync(Category? category) =>
        category is null ? Task.CompletedTask
            : _navigator.GoToResultsAsync(new SearchRequest(CategoryId: category.Id), category.Name);

    [RelayCommand]
    private Task ViewAllAsync() => OpenCategoryAsync(Selected?.Category);

    [RelayCommand]
    private Task SearchAsync()
    {
        var query = SearchText.Trim();
        return query.Length == 0 ? Task.CompletedTask : _navigator.GoToResultsAsync(new SearchRequest(query));
    }
}

/// <summary>A row in the side list; the chosen one is highlighted.</summary>
public sealed partial class CategoryChoice(Category category) : ObservableObject
{
    public Category Category { get; } = category;

    public string Name => Category.Name;

    [ObservableProperty]
    public partial bool IsSelected { get; set; }
}
