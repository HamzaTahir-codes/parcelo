using CommunityToolkit.Maui.Alerts;
using CommunityToolkit.Maui.Core;
using Parcelo.Core.Services;

namespace Parcelo.Services;

/// <summary>Snackbars (with Undo, P3), action sheets and the system share sheet.</summary>
public sealed class Feedback : IFeedback
{
    public Task ShowAsync(string message, string? actionText = null, Func<Task>? action = null) =>
        MainThread.InvokeOnMainThreadAsync(async () =>
        {
            var options = new SnackbarOptions
            {
                BackgroundColor = Colour("Ink"),
                TextColor = Colour("White"),
                ActionButtonTextColor = Colour("Yellow"),
                CornerRadius = new CornerRadius(12),
                Font = Microsoft.Maui.Font.OfSize("HankenMedium", 15),
                ActionButtonFont = Microsoft.Maui.Font.OfSize("HankenBold", 15),
            };
            var snackbar = Snackbar.Make(
                message,
                action is null ? null : () => _ = action(),
                actionText ?? string.Empty,
                TimeSpan.FromSeconds(action is null ? 3 : 5),
                options);
            await snackbar.Show();
        });

    public Task<string?> ChooseAsync(string title, IReadOnlyList<string> choices) =>
        MainThread.InvokeOnMainThreadAsync(async () =>
        {
            var picked = await Shell.Current.DisplayActionSheetAsync(title, "Cancel", null, choices.ToArray());
            return picked is null || picked == "Cancel" ? null : picked;
        });

    public Task ShareAsync(string title, string text) =>
        Share.Default.RequestAsync(new ShareTextRequest { Title = title, Text = text });

    private static Color Colour(string key) =>
        Application.Current?.Resources.TryGetValue(key, out var value) == true && value is Color colour ? colour : Colors.Black;
}
