using Parcelo.Features.Shopper;

namespace Parcelo
{
    public partial class AppShell : Shell
    {
        public AppShell()
        {
            InitializeComponent();

            // Screens opened on top of a tab. Pages come from DI (MauiProgram).
            Routing.RegisterRoute(ProductPage.Route, typeof(ProductPage));
            Routing.RegisterRoute(SearchResultsPage.Route, typeof(SearchResultsPage));
        }
    }
}
