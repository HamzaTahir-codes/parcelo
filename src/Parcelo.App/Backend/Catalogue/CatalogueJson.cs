using System.Text.Json.Serialization;

namespace Parcelo.Backend.Catalogue;

// The JSON the database functions in supabase/migrations/20261225100000_shopper_reads.sql return.
// Source-generated, so it keeps working when release builds trim unused code.

internal sealed record CardJson(
    [property: JsonPropertyName("id")] Guid Id,
    [property: JsonPropertyName("title")] string Title,
    [property: JsonPropertyName("currency")] string Currency,
    [property: JsonPropertyName("price")] decimal? Price,
    [property: JsonPropertyName("compare_at")] decimal? CompareAt,
    [property: JsonPropertyName("in_stock")] bool InStock,
    [property: JsonPropertyName("rating_avg")] decimal RatingAvg,
    [property: JsonPropertyName("rating_count")] int RatingCount,
    [property: JsonPropertyName("store_name")] string? StoreName,
    [property: JsonPropertyName("image_path")] string? ImagePath);

internal sealed record CategoryJson(
    [property: JsonPropertyName("id")] Guid Id,
    [property: JsonPropertyName("parent_id")] Guid? ParentId,
    [property: JsonPropertyName("name")] string Name,
    [property: JsonPropertyName("slug")] string Slug,
    [property: JsonPropertyName("icon")] string? Icon,
    [property: JsonPropertyName("position")] int Position);

internal sealed record DealsPayloadJson([property: JsonPropertyName("subtitle")] string? Subtitle);

internal sealed record DealsJson(
    [property: JsonPropertyName("title")] string? Title,
    [property: JsonPropertyName("payload")] DealsPayloadJson? Payload);

internal sealed record HomeJson(
    [property: JsonPropertyName("deals")] DealsJson? Deals,
    [property: JsonPropertyName("shortcuts")] List<CategoryJson> Shortcuts,
    [property: JsonPropertyName("picked")] List<CardJson> Picked);

internal sealed record SearchJson(
    [property: JsonPropertyName("total")] int Total,
    [property: JsonPropertyName("items")] List<CardJson> Items);

internal sealed record StoreJson(
    [property: JsonPropertyName("id")] Guid Id,
    [property: JsonPropertyName("name")] string? Name,
    [property: JsonPropertyName("rating_avg")] decimal RatingAvg,
    [property: JsonPropertyName("rating_count")] int RatingCount,
    [property: JsonPropertyName("return_window_days")] int ReturnWindowDays,
    [property: JsonPropertyName("handling_days")] int HandlingDays,
    [property: JsonPropertyName("holiday_mode")] bool HolidayMode,
    [property: JsonPropertyName("holiday_message")] string? HolidayMessage);

internal sealed record ImageJson(
    [property: JsonPropertyName("path")] string Path,
    [property: JsonPropertyName("alt")] string? Alt);

internal sealed record VariantJson(
    [property: JsonPropertyName("id")] Guid Id,
    [property: JsonPropertyName("options")] Dictionary<string, string>? Options,
    [property: JsonPropertyName("price")] decimal Price,
    [property: JsonPropertyName("compare_at")] decimal? CompareAt,
    [property: JsonPropertyName("available")] int Available,
    [property: JsonPropertyName("low_stock_threshold")] int LowStockThreshold);

internal sealed record SpecificationJson(
    [property: JsonPropertyName("name")] string? Name,
    [property: JsonPropertyName("value")] string? Value);

internal sealed record ProductJson(
    [property: JsonPropertyName("id")] Guid Id,
    [property: JsonPropertyName("title")] string Title,
    [property: JsonPropertyName("brand")] string? Brand,
    [property: JsonPropertyName("description")] string? Description,
    [property: JsonPropertyName("specifications")] List<SpecificationJson>? Specifications,
    [property: JsonPropertyName("currency")] string Currency,
    [property: JsonPropertyName("rating_avg")] decimal RatingAvg,
    [property: JsonPropertyName("rating_count")] int RatingCount,
    [property: JsonPropertyName("store")] StoreJson Store,
    [property: JsonPropertyName("images")] List<ImageJson> Images,
    [property: JsonPropertyName("variants")] List<VariantJson> Variants);

[JsonSerializable(typeof(HomeJson))]
[JsonSerializable(typeof(SearchJson))]
[JsonSerializable(typeof(ProductJson))]
[JsonSerializable(typeof(List<CardJson>))]
[JsonSerializable(typeof(List<CategoryJson>))]
[JsonSerializable(typeof(int))]
internal sealed partial class CatalogueJsonContext : JsonSerializerContext;
