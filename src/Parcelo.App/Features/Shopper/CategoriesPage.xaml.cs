using Parcelo.Core.Models;
using Parcelo.Core.ViewModels.Shopper;

namespace Parcelo.Features.Shopper;

public partial class CategoriesPage : ContentPage
{
    private readonly CategoriesViewModel _viewModel;

    public CategoriesPage(CategoriesViewModel viewModel)
    {
        InitializeComponent();
        BindingContext = _viewModel = viewModel;
    }

    private void OnTopLevelTapped(object? sender, TappedEventArgs e)
    {
        if (e.Parameter is CategoryChoice choice)
            _viewModel.SelectCommand.Execute(choice);
    }

    private async void OnCategoryTapped(object? sender, TappedEventArgs e)
    {
        if (e.Parameter is Category category)
            await _viewModel.OpenCategoryCommand.ExecuteAsync(category);
    }
}
