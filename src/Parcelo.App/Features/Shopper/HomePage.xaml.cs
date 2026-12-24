using Parcelo.Core.Models;
using Parcelo.Core.ViewModels.Shopper;

namespace Parcelo.Features.Shopper;

public partial class HomePage : ContentPage
{
    private readonly HomeViewModel _viewModel;

    public HomePage(HomeViewModel viewModel)
    {
        InitializeComponent();
        BindingContext = _viewModel = viewModel;
    }

    // Taps inside item templates come here and go on to the view model.
    private async void OnProductTapped(object? sender, TappedEventArgs e)
    {
        if (e.Parameter is ProductCard card)
            await _viewModel.OpenProductCommand.ExecuteAsync(card);
    }

    private async void OnCategoryTapped(object? sender, TappedEventArgs e)
    {
        if (e.Parameter is Category category)
            await _viewModel.OpenCategoryCommand.ExecuteAsync(category);
    }
}
