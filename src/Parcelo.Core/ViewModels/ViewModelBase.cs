using CommunityToolkit.Mvvm.ComponentModel;

namespace Parcelo.Core.ViewModels;

/// <summary>Base for every screen's view model. Pages bind to these with compiled bindings.</summary>
public abstract partial class ViewModelBase : ObservableObject
{
    [ObservableProperty]
    public partial bool IsBusy { get; set; }

    [ObservableProperty]
    public partial string Title { get; set; } = string.Empty;
}
