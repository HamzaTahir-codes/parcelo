using Parcelo.Core.Models;
using Parcelo.Core.ViewModels.Shopper;

namespace Parcelo.Features.Shopper;

public partial class ProductPage : ContentPage, IQueryAttributable
{
    public const string Route = "product";

    private readonly ProductViewModel _viewModel;

    public ProductPage(ProductViewModel viewModel)
    {
        InitializeComponent();
        BindingContext = _viewModel = viewModel;
        Gallery.IndicatorView = Dots;
    }

    public void ApplyQueryAttributes(IDictionary<string, object> query)
    {
        if (query.TryGetValue("id", out var value) && value is Guid id)
            _ = _viewModel.StartAsync(id);
    }

    // A zoomed photo is being moved around, so the gallery mustn't swipe to the next one.
    private void OnZoomChanged(object? sender, bool zoomed) => Gallery.IsSwipeEnabled = !zoomed;

    private void OnOptionTapped(object? sender, TappedEventArgs e)
    {
        if (e.Parameter is OptionValue option)
            _viewModel.ChooseCommand.Execute(option);
    }

    private async void OnProductTapped(object? sender, TappedEventArgs e)
    {
        if (e.Parameter is ProductCard card)
            await _viewModel.OpenProductCommand.ExecuteAsync(card);
    }
}
