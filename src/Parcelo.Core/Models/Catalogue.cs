using System.Globalization;

namespace Parcelo.Core.Models;

/// <summary>A category in the tree (S9). Top-level ones have no parent.</summary>
public sealed record Category(Guid Id, Guid? ParentId, string Name, string Slug, string? Icon, int Position)
{
    /// <summary>For the round shortcut tile when the category has no picture yet.</summary>
    public string Initial => Name.Length > 0 ? Name[..1].ToUpper(CultureInfo.CurrentCulture) : "?";
}

/// <summary>What a product tile shows on Home, in results and under "Similar products".</summary>
public sealed record ProductCard(
    Guid Id,
    string Title,
    Money Price,
    Money? WasPrice,
    bool InStock,
    decimal Rating,
    int RatingCount,
    string? StoreName,
    string? ImageUrl)
{
    public int DiscountPercent => Pricing.DiscountPercent(Price, WasPrice);
    public bool HasDiscount => DiscountPercent > 0;
    public bool IsSoldOut => !InStock;
    public bool HasImage => ImageUrl is not null;
    public bool HasNoImage => ImageUrl is null;
    public string PriceText => Price.Display();
    public string? WasPriceText => HasDiscount ? WasPrice!.Value.Display() : null;
    public string DiscountText => $"{DiscountPercent}% off";
    public bool HasRating => RatingCount > 0;
    public string RatingText => Rating.ToString("0.0", CultureInfo.CurrentCulture);
    public string RatingCountText => $"({RatingCount.ToString("N0", CultureInfo.CurrentCulture)})";

    /// <summary>One sentence for screen readers, so the tile is read as a whole.</summary>
    public string Description =>
        string.Join(", ", new[]
        {
            Title,
            PriceText,
            HasDiscount ? $"was {WasPriceText}, {DiscountText}" : null,
            HasRating ? $"rated {RatingText} from {RatingCount:N0} ratings" : null,
            InStock ? null : "sold out",
        }.Where(part => part is not null));
}

/// <summary>The one slim deals strip on Home (S8, S16).</summary>
public sealed record DealsStrip(string Title, string? Subtitle);

public sealed record HomeFeed(DealsStrip? Deals, IReadOnlyList<Category> Shortcuts, IReadOnlyList<ProductCard> Picked);

public enum SearchSort
{
    BestMatch,
    PriceLowToHigh,
    TopRated,
    Newest,
}

/// <summary>A search (S14), a category's products (S9) or deals (S16). All three use the results screen.</summary>
public sealed record SearchRequest(
    string? Query = null,
    Guid? CategoryId = null,
    bool DealsOnly = false,
    SearchSort Sort = SearchSort.BestMatch,
    int Offset = 0,
    int PageSize = 20);

public sealed record SearchResult(int Total, IReadOnlyList<ProductCard> Items);

public sealed record ProductImage(string Url, string? AltText);

/// <summary>One buyable choice, such as size 9 in Pine. Options are name to value, e.g. "Colour" to "Pine".</summary>
public sealed record ProductVariant(
    Guid Id,
    IReadOnlyDictionary<string, string> Options,
    Money Price,
    Money? WasPrice,
    int Available,
    int LowStockThreshold)
{
    public bool IsSoldOut => Available <= 0;
    public bool IsLow => !IsSoldOut && Available <= LowStockThreshold;
}

public sealed record Specification(string Name, string Value);

public sealed record StoreSummary(
    Guid Id,
    string Name,
    decimal Rating,
    int RatingCount,
    int ReturnWindowDays,
    int HandlingDays,
    bool OnHoliday,
    string? HolidayMessage);

/// <summary>The product page (S18–S21).</summary>
public sealed record ProductDetail(
    Guid Id,
    string Title,
    string? Brand,
    string? Description,
    IReadOnlyList<Specification> Specifications,
    decimal Rating,
    int RatingCount,
    StoreSummary Store,
    IReadOnlyList<ProductImage> Images,
    IReadOnlyList<ProductVariant> Variants);

public static class Pricing
{
    public static int DiscountPercent(Money price, Money? was) =>
        was is { } before && before.Currency == price.Currency && before.Amount > price.Amount && before.Amount > 0
            ? (int)Math.Round((1 - price.Amount / before.Amount) * 100, MidpointRounding.AwayFromZero)
            : 0;
}
