using System.Windows.Input;

namespace Parcelo.Controls;

/// <summary>
/// The search field with its yellow submit button beside it (a rule from the spec). The text stays in
/// the field after searching. Camera search (S12) will add a button here later.
/// </summary>
public sealed class SearchField : Grid
{
    public static readonly BindableProperty TextProperty = BindableProperty.Create(
        nameof(Text), typeof(string), typeof(SearchField), string.Empty, BindingMode.TwoWay,
        propertyChanged: (field, _, value) => ((SearchField)field)._entry.Text = value as string ?? string.Empty);

    public static readonly BindableProperty CommandProperty = BindableProperty.Create(
        nameof(Command), typeof(ICommand), typeof(SearchField));

    private readonly Entry _entry;

    public SearchField()
    {
        ColumnDefinitions = [new ColumnDefinition(GridLength.Star), new ColumnDefinition(GridLength.Auto)];
        ColumnSpacing = 8;

        _entry = new Entry
        {
            Placeholder = "Search products and stores",
            ReturnType = ReturnType.Search,
            ClearButtonVisibility = ClearButtonVisibility.WhileEditing,
            VerticalOptions = LayoutOptions.Center,
        };
        SemanticProperties.SetDescription(_entry, "Search");
        _entry.TextChanged += (_, e) => Text = e.NewTextValue ?? string.Empty;
        _entry.Completed += (_, _) => Submit();

        var outline = new Border { Content = _entry };
        outline.SetDynamicResource(StyleProperty, "Field");

        var submit = new Button
        {
            ImageSource = "icon_search.png",
            Padding = new Thickness(0),
            WidthRequest = 48,
            HeightRequest = 48,
        };
        submit.SetDynamicResource(StyleProperty, "HighlightButton");
        SemanticProperties.SetDescription(submit, "Search");
        submit.Clicked += (_, _) => Submit();

        this.Add(outline, 0, 0);
        this.Add(submit, 1, 0);
    }

    public string Text
    {
        get => (string)GetValue(TextProperty);
        set => SetValue(TextProperty, value);
    }

    public ICommand? Command
    {
        get => (ICommand?)GetValue(CommandProperty);
        set => SetValue(CommandProperty, value);
    }

    private void Submit()
    {
        _entry.Unfocus();
        if (Command?.CanExecute(null) == true)
            Command.Execute(null);
    }
}
