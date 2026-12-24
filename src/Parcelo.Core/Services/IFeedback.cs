namespace Parcelo.Core.Services;

/// <summary>Short messages and choices shown over the current screen.</summary>
public interface IFeedback
{
    /// <summary>A short message at the bottom, with an optional action such as Undo (P3).</summary>
    Task ShowAsync(string message, string? actionText = null, Func<Task>? action = null);

    /// <summary>A list of choices. Returns the one picked, or null when cancelled.</summary>
    Task<string?> ChooseAsync(string title, IReadOnlyList<string> choices);

    Task ShareAsync(string title, string text);
}
