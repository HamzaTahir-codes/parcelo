using System.Diagnostics;
using CommunityToolkit.Mvvm.ComponentModel;

namespace Parcelo.Core.ViewModels;

/// <summary>Base for every screen's view model. Pages bind to these with compiled bindings.</summary>
public abstract partial class ViewModelBase : ObservableObject
{
    protected const string LoadFailedMessage = "We couldn't load this. Check your connection and try again.";

    /// <summary>Pull to refresh and other work that keeps the content on screen.</summary>
    [ObservableProperty]
    public partial bool IsBusy { get; set; }

    [ObservableProperty]
    public partial string Title { get; set; } = string.Empty;

    /// <summary>First load: the page shows layout-matching placeholders (P2) instead of content.</summary>
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(ShowContent))]
    public partial bool IsLoading { get; set; }

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(HasError), nameof(ShowContent))]
    public partial string? ErrorMessage { get; set; }

    public bool HasError => ErrorMessage is not null;

    public bool ShowContent => !IsLoading && !HasError;

    /// <summary>Runs a load, showing placeholders when asked and an error with "Try again" if it fails.</summary>
    protected async Task<bool> RunLoadAsync(Func<Task> work, bool showPlaceholders = true)
    {
        ErrorMessage = null;
        IsLoading = showPlaceholders;
        try
        {
            await work();
            return true;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            Debug.WriteLine(ex);
            ErrorMessage = LoadFailedMessage;
            return false;
        }
        finally
        {
            IsLoading = false;
        }
    }
}
