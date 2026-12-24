using System.Text.Json;
using System.Text.Json.Serialization.Metadata;
using Parcelo.Core.Models;
using Parcelo.Core.Services;

namespace Parcelo.Backend.Catalogue;

/// <summary>
/// Browsing, through the database functions in supabase/migrations/20261225100000_shopper_reads.sql.
/// One call per screen; row-level security decides what comes back.
/// </summary>
public sealed class SupabaseCatalogService(SupabaseClientProvider supabase) : ICatalogService, ICartService
{
    private const string ProductImages = "product-images";

    public async Task<HomeFeed> GetHomeAsync(CancellationToken cancellationToken = default)
    {
        // Region choice (S2) isn't built yet: null shows the sections meant for every region.
        var home = await CallAsync("home_feed", new() { ["region"] = null }, CatalogueJsonContext.Default.HomeJson);
        var deals = home?.Deals is { Title: { Length: > 0 } title } d ? new DealsStrip(title, d.Payload?.Subtitle) : null;
        return new HomeFeed(deals,
                            home?.Shortcuts.Select(ToCategory).ToList() ?? [],
                            home?.Picked.Select(ToCard).OfType<ProductCard>().ToList() ?? []);
    }

    public async Task<IReadOnlyList<Category>> GetCategoriesAsync(CancellationToken cancellationToken = default)
    {
        var rows = await CallAsync("category_tree", null, CatalogueJsonContext.Default.ListCategoryJson);
        return rows?.Select(ToCategory).ToList() ?? [];
    }

    public async Task<SearchResult> SearchAsync(SearchRequest request, CancellationToken cancellationToken = default)
    {
        var result = await CallAsync("search_products", new()
        {
            ["query"] = string.IsNullOrWhiteSpace(request.Query) ? null : request.Query.Trim(),
            ["category"] = request.CategoryId,
            ["deals_only"] = request.DealsOnly,
            ["sort"] = request.Sort switch
            {
                SearchSort.PriceLowToHigh => "price_asc",
                SearchSort.TopRated => "rating",
                SearchSort.Newest => "newest",
                _ => "best",
            },
            ["page_size"] = request.PageSize,
            ["page_offset"] = request.Offset,
        }, CatalogueJsonContext.Default.SearchJson);

        return result is null
            ? new SearchResult(0, [])
            : new SearchResult(result.Total, result.Items.Select(ToCard).OfType<ProductCard>().ToList());
    }

    public async Task<ProductDetail?> GetProductAsync(Guid productId, CancellationToken cancellationToken = default)
    {
        var p = await CallAsync("product_detail", new() { ["product"] = productId }, CatalogueJsonContext.Default.ProductJson);
        if (p is null)
            return null;

        var store = new StoreSummary(p.Store.Id, p.Store.Name ?? "Store", p.Store.RatingAvg, p.Store.RatingCount,
                                     p.Store.ReturnWindowDays, p.Store.HandlingDays, p.Store.HolidayMode,
                                     p.Store.HolidayMessage);
        return new ProductDetail(
            p.Id, p.Title, p.Brand, p.Description,
            p.Specifications?
                .Where(s => !string.IsNullOrWhiteSpace(s.Name) && !string.IsNullOrWhiteSpace(s.Value))
                .Select(s => new Specification(s.Name!, s.Value!)).ToList() ?? [],
            p.RatingAvg, p.RatingCount, store,
            p.Images.Select(i => new ProductImage(supabase.PublicFileUrl(ProductImages, i.Path), i.Alt)).ToList(),
            p.Variants.Select(v => new ProductVariant(
                v.Id,
                v.Options ?? [],
                new Money(v.Price, p.Currency),
                v.CompareAt is { } was ? new Money(was, p.Currency) : null,
                v.Available,
                v.LowStockThreshold)).ToList());
    }

    public async Task<IReadOnlyList<ProductCard>> GetSimilarAsync(Guid productId, CancellationToken cancellationToken = default)
    {
        var rows = await CallAsync("similar_products", new() { ["product"] = productId }, CatalogueJsonContext.Default.ListCardJson);
        return rows?.Select(ToCard).OfType<ProductCard>().ToList() ?? [];
    }

    public async Task ReportListingAsync(Guid productId, string reason, CancellationToken cancellationToken = default)
    {
        var client = await supabase.GetAsync();
        await client.Rpc("report_listing", new Dictionary<string, object?> { ["product"] = productId, ["reason"] = reason });
    }

    public async Task<int> ChangeQuantityAsync(Guid variantId, int change, CancellationToken cancellationToken = default) =>
        await CallAsync("change_cart_quantity", new() { ["variant"] = variantId, ["change"] = change },
                        CatalogueJsonContext.Default.Int32);

    private async Task<T?> CallAsync<T>(string function, Dictionary<string, object?>? parameters, JsonTypeInfo<T> type)
    {
        var client = await supabase.GetAsync();
        var response = await client.Rpc(function, parameters ?? []);
        return string.IsNullOrWhiteSpace(response.Content) || response.Content == "null"
            ? default
            : JsonSerializer.Deserialize(response.Content, type);
    }

    private static Category ToCategory(CategoryJson c) => new(c.Id, c.ParentId, c.Name, c.Slug, c.Icon, c.Position);

    private ProductCard? ToCard(CardJson c) =>
        c.Price is not { } price ? null   // no active variant yet: nothing to sell
            : new ProductCard(
                c.Id, c.Title,
                new Money(price, c.Currency),
                c.CompareAt is { } was ? new Money(was, c.Currency) : null,
                c.InStock, c.RatingAvg, c.RatingCount, c.StoreName,
                string.IsNullOrWhiteSpace(c.ImagePath) ? null : supabase.PublicFileUrl(ProductImages, c.ImagePath));
}
