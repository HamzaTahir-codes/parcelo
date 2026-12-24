using System.Collections.ObjectModel;
using System.Globalization;
using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using Parcelo.Core.Models;
using Parcelo.Core.Services;

namespace Parcelo.Core.ViewModels.Shopper;

/// <summary>
/// The product page: gallery (S18), variants (S19), price and delivery (S20), details (S21),
/// share and report (S29), add to cart (S30). Design: Product.dc.html.
/// </summary>
public sealed partial class ProductViewModel : ViewModelBase
{
    public static IReadOnlyList<string> ReportReasons { get; } =
    [
        "It's counterfeit",
        "It's prohibited or unsafe",
        "The details are wrong",
        "It's offensive",
        "Something else",
    ];

    private readonly ICatalogService _catalog;
    private readonly ICartService _cart;
    private readonly ISessionService _session;
    private readonly INavigator _navigator;
    private readonly IFeedback _feedback;
    private readonly Dictionary<string, string> _chosen = new(StringComparer.Ordinal);
    private Guid _productId;

    public ProductViewModel(ICatalogService catalog, ICartService cart, ISessionService session,
                            INavigator navigator, IFeedback feedback)
    {
        _catalog = catalog;
        _cart = cart;
        _session = session;
        _navigator = navigator;
        _feedback = feedback;
    }

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(StoreName), nameof(RatingText), nameof(RatingCountText), nameof(HasRating),
                              nameof(HasDescription), nameof(HasSpecifications), nameof(DeliveryText),
                              nameof(ReturnsText), nameof(IsOnHoliday), nameof(HolidayText))]
    public partial ProductDetail? Product { get; set; }

    public ObservableCollection<ProductImage> Images { get; } = [];

    public ObservableCollection<OptionGroup> OptionGroups { get; } = [];

    public ObservableCollection<ProductCard> Similar { get; } = [];

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(PhotoCountText))]
    public partial int ImagePosition { get; set; }

    public bool HasImages => Images.Count > 0;

    public string PhotoCountText => Images.Count switch
    {
        0 => "No photos yet",
        1 => "Pinch to zoom",
        _ => $"{ImagePosition + 1} of {Images.Count}, pinch to zoom",
    };

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(PriceText), nameof(WasPriceText), nameof(HasDiscount), nameof(DiscountText),
                              nameof(StockText), nameof(IsInStock), nameof(IsLowStock), nameof(IsSoldOut),
                              nameof(CanAddToCart), nameof(AddButtonText))]
    [NotifyCanExecuteChangedFor(nameof(AddToCartCommand))]
    public partial ProductVariant? SelectedVariant { get; set; }

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(CanAddToCart))]
    [NotifyCanExecuteChangedFor(nameof(AddToCartCommand))]
    public partial bool IsAdding { get; set; }

    public string StoreName => Product?.Store.Name ?? string.Empty;
    public bool HasRating => Product?.RatingCount > 0;
    public string RatingText => Product?.Rating.ToString("0.0", CultureInfo.CurrentCulture) ?? string.Empty;
    public string RatingCountText => Product is null ? string.Empty
        : Product.RatingCount == 1 ? "(1 review)" : $"({Product.RatingCount.ToString("N0", CultureInfo.CurrentCulture)} reviews)";

    public string PriceText => SelectedVariant?.Price.Display() ?? "Not available";
    public bool HasDiscount => SelectedVariant is { } v && Pricing.DiscountPercent(v.Price, v.WasPrice) > 0;
    public string? WasPriceText => HasDiscount ? SelectedVariant!.WasPrice!.Value.Display() : null;
    public string DiscountText => SelectedVariant is { } v ? $"{Pricing.DiscountPercent(v.Price, v.WasPrice)}% off" : string.Empty;

    public bool IsSoldOut => SelectedVariant is null || SelectedVariant.IsSoldOut;
    public bool IsLowStock => SelectedVariant is { IsLow: true };
    public bool IsInStock => SelectedVariant is { IsSoldOut: false, IsLow: false };
    public string StockText => SelectedVariant switch
    {
        null => "Not available",
        { IsSoldOut: true } => "Sold out",
        { IsLow: true, Available: var n } => n == 1 ? "Only 1 left" : $"Only {n} left",
        _ => "In stock",
    };

    public bool CanAddToCart => !IsSoldOut && !IsAdding;
    public string AddButtonText => IsSoldOut ? "Sold out" : "Add to cart";

    public bool HasDescription => !string.IsNullOrWhiteSpace(Product?.Description);
    public bool HasSpecifications => Product?.Specifications.Count > 0;

    public string DeliveryText => Product?.Store.HandlingDays switch
    {
        null => string.Empty,
        0 => "Ships today from the store",
        1 => "Ships within 1 day from the store",
        var days => $"Ships within {days} days from the store",
    };

    public string ReturnsText => Product?.Store.ReturnWindowDays switch
    {
        null => string.Empty,
        0 => "This store doesn't take returns",
        var days => $"Returns within {days} days",
    };

    public bool IsOnHoliday => Product?.Store.OnHoliday == true;
    public string HolidayText => string.IsNullOrWhiteSpace(Product?.Store.HolidayMessage)
        ? "This store is on holiday. Orders ship when it's back."
        : Product!.Store.HolidayMessage!;

    public bool HasSimilar => Similar.Count > 0;

    /// <summary>Called by the page with the product id from navigation.</summary>
    public async Task StartAsync(Guid productId)
    {
        _productId = productId;
        await LoadAsync();
    }

    [RelayCommand]
    private Task RetryAsync() => LoadAsync();

    private async Task LoadAsync()
    {
        var found = await RunLoadAsync(async () =>
        {
            var product = await _catalog.GetProductAsync(_productId)
                          ?? throw new InvalidOperationException("This product isn't available any more.");
            Show(product);
        });

        if (!found)
            return;

        try
        {
            var similar = await _catalog.GetSimilarAsync(_productId);
            Similar.Clear();
            foreach (var card in similar)
                Similar.Add(card);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            System.Diagnostics.Debug.WriteLine(ex);   // Optional section: leave it out.
        }
        OnPropertyChanged(nameof(HasSimilar));
    }

    private void Show(ProductDetail product)
    {
        Title = product.Title;

        Images.Clear();
        foreach (var image in product.Images)
            Images.Add(image);
        ImagePosition = 0;
        OnPropertyChanged(nameof(HasImages));
        OnPropertyChanged(nameof(PhotoCountText));

        // Option groups in the order they first appear, values in variant order.
        OptionGroups.Clear();
        foreach (var name in product.Variants.SelectMany(v => v.Options.Keys).Distinct())
        {
            var values = product.Variants
                .Where(v => v.Options.ContainsKey(name))
                .Select(v => v.Options[name])
                .Distinct()
                .Select(value => new OptionValue(name, value));
            OptionGroups.Add(new OptionGroup(name, values));
        }

        _chosen.Clear();
        var first = product.Variants.FirstOrDefault(v => !v.IsSoldOut) ?? product.Variants.FirstOrDefault();
        if (first is not null)
            foreach (var (name, value) in first.Options)
                _chosen[name] = value;

        Product = product;
        Refresh();
    }

    [RelayCommand]
    private void Choose(OptionValue? option)
    {
        if (option is null || Product is null)
            return;

        _chosen[option.Group] = option.Value;
        if (Match(_chosen) is null)
        {
            // That combination doesn't exist: keep the new choice and move the others to the closest variant.
            var closest = Product.Variants
                .Where(v => v.Options.TryGetValue(option.Group, out var value) && value == option.Value)
                .OrderBy(v => v.IsSoldOut)
                .ThenByDescending(v => v.Options.Count(o => _chosen.TryGetValue(o.Key, out var c) && c == o.Value))
                .FirstOrDefault();
            if (closest is not null)
                foreach (var (name, value) in closest.Options)
                    _chosen[name] = value;
        }
        Refresh();
    }

    private void Refresh()
    {
        if (Product is null)
            return;

        SelectedVariant = Match(_chosen);
        foreach (var group in OptionGroups)
        {
            _chosen.TryGetValue(group.Name, out var selected);
            group.SelectedValue = selected;
            foreach (var value in group.Values)
            {
                value.IsSelected = value.Value == selected;
                var wanted = new Dictionary<string, string>(_chosen, StringComparer.Ordinal) { [group.Name] = value.Value };
                value.IsAvailable = Match(wanted) is { IsSoldOut: false };
            }
        }
    }

    private ProductVariant? Match(IReadOnlyDictionary<string, string> options) =>
        Product?.Variants.FirstOrDefault(v =>
            v.Options.Count == options.Count(o => v.Options.ContainsKey(o.Key))
            && v.Options.All(o => options.TryGetValue(o.Key, out var value) && value == o.Value));

    [RelayCommand(CanExecute = nameof(CanAddToCart))]
    private async Task AddToCartAsync()
    {
        if (SelectedVariant is not { IsSoldOut: false } variant || IsAdding)
            return;

        IsAdding = true;
        try
        {
            if (!await _session.EnsureSessionAsync())
            {
                await _feedback.ShowAsync("We couldn't start a guest session. Check your connection and try again.");
                return;
            }

            // Optimistic (P3): say it's added straight away; take it back if the server says no.
            var adding = _cart.ChangeQuantityAsync(variant.Id, 1);
            _ = _feedback.ShowAsync("Added to your cart", "Undo", async () =>
            {
                try
                {
                    await adding;
                    await _cart.ChangeQuantityAsync(variant.Id, -1);
                }
                catch (Exception ex) when (ex is not OperationCanceledException)
                {
                    System.Diagnostics.Debug.WriteLine(ex);
                    await _feedback.ShowAsync("We couldn't undo that. Check your cart.");
                }
            });
            await adding;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            System.Diagnostics.Debug.WriteLine(ex);
            await _feedback.ShowAsync("We couldn't add it to your cart. Try again.");
        }
        finally
        {
            IsAdding = false;
        }
    }

    [RelayCommand]
    private Task ShareAsync()
    {
        if (Product is null)
            return Task.CompletedTask;
        var text = SelectedVariant is null
            ? $"{Product.Title} from {Product.Store.Name}, on Parcelo"
            : $"{Product.Title}, {PriceText} from {Product.Store.Name}, on Parcelo";
        return _feedback.ShareAsync(Product.Title, text);
    }

    [RelayCommand]
    private async Task ReportAsync()
    {
        if (Product is null)
            return;

        var reason = await _feedback.ChooseAsync("What's wrong with this listing?", ReportReasons);
        if (reason is null)
            return;

        try
        {
            if (!await _session.EnsureSessionAsync())
                throw new InvalidOperationException("No session.");
            await _catalog.ReportListingAsync(Product.Id, reason);
            await _feedback.ShowAsync("Thanks. We'll look at this listing.");
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            System.Diagnostics.Debug.WriteLine(ex);
            await _feedback.ShowAsync("We couldn't send your report. Try again.");
        }
    }

    [RelayCommand]
    private Task OpenProductAsync(ProductCard? card) =>
        card is null ? Task.CompletedTask : _navigator.GoToProductAsync(card.Id);
}

/// <summary>One option such as Size, with its values as chips.</summary>
public sealed partial class OptionGroup(string name, IEnumerable<OptionValue> values) : ObservableObject
{
    public string Name { get; } = name;

    public IReadOnlyList<OptionValue> Values { get; } = values.ToList();

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(Label))]
    public partial string? SelectedValue { get; set; }

    public string Label => SelectedValue is null ? Name : $"{Name}: {SelectedValue}";
}

/// <summary>A chip. Sold-out values can still be chosen, so people can see the price, but say so.</summary>
public sealed partial class OptionValue(string group, string value) : ObservableObject
{
    public string Group { get; } = group;

    public string Value { get; } = value;

    [ObservableProperty]
    public partial bool IsSelected { get; set; }

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(Description))]
    public partial bool IsAvailable { get; set; } = true;

    public string Description => IsAvailable ? $"{Group} {Value}" : $"{Group} {Value}, sold out";
}
