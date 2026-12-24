using Parcelo.Core.ViewModels.Shopper;

namespace Parcelo.Features.Shopper;

public partial class HomePage : ContentPage
{
    public HomePage(HomeViewModel viewModel)
    {
        InitializeComponent();
        BindingContext = viewModel;
    }
}
