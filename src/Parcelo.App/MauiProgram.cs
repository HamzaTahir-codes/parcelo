using CommunityToolkit.Maui;
using Microsoft.Extensions.Logging;
using Parcelo.Backend;
using Parcelo.Backend.Catalogue;
using Parcelo.Core.Services;
using Parcelo.Services;
using Parcelo.Core.ViewModels.Shopper;
using Parcelo.Features.Shopper;

namespace Parcelo
{
    public static class MauiProgram
    {
        public static MauiApp CreateMauiApp()
        {
            var builder = MauiApp.CreateBuilder();
            builder
                .UseMauiApp<App>()
                .UseMauiCommunityToolkit()
                .ConfigureFonts(fonts =>
                {
                    // Two families in the app (P6), plus Arabic for right-to-left (P11).
                    fonts.AddFont("BricolageGrotesque-SemiBold.ttf", "BricolageSemiBold");
                    fonts.AddFont("BricolageGrotesque-Bold.ttf", "BricolageBold");
                    fonts.AddFont("HankenGrotesk-Regular.ttf", "HankenRegular");
                    fonts.AddFont("HankenGrotesk-Medium.ttf", "HankenMedium");
                    fonts.AddFont("HankenGrotesk-SemiBold.ttf", "HankenSemiBold");
                    fonts.AddFont("HankenGrotesk-Bold.ttf", "HankenBold");
                    fonts.AddFont("IBMPlexSansArabic-Regular.ttf", "PlexArabicRegular");
                    fonts.AddFont("IBMPlexSansArabic-SemiBold.ttf", "PlexArabicSemiBold");
                    fonts.AddFont("IBMPlexSansArabic-Bold.ttf", "PlexArabicBold");
                });

            // Supabase: one client for the whole app, started on first use.
            builder.Services.AddSingleton<SecureStorageSessionPersistence>();
            builder.Services.AddSingleton<SupabaseClientProvider>();
            builder.Services.AddSingleton<SupabaseCatalogService>();
            builder.Services.AddSingleton<ICatalogService>(s => s.GetRequiredService<SupabaseCatalogService>());
            builder.Services.AddSingleton<ICartService>(s => s.GetRequiredService<SupabaseCatalogService>());
            builder.Services.AddSingleton<ISessionService, SupabaseSessionService>();

            // App services the view models use through interfaces in Core.
            builder.Services.AddSingleton<INavigator, ShellNavigator>();
            builder.Services.AddSingleton<IFeedback, Feedback>();

            // Pages and their view models. Shell builds pages through DI, so constructor injection works.
            builder.Services.AddTransient<HomePage>().AddTransient<HomeViewModel>();
            builder.Services.AddTransient<CategoriesPage>().AddTransient<CategoriesViewModel>();
            builder.Services.AddTransient<SearchResultsPage>().AddTransient<SearchViewModel>();
            builder.Services.AddTransient<ProductPage>().AddTransient<ProductViewModel>();

#if DEBUG
            builder.Logging.AddDebug();
#endif

            return builder.Build();
        }
    }
}
