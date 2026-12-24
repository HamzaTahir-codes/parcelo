using System.Text.Json;

namespace Parcelo.Backend;

/// <summary>
/// Project URL and publishable (anon) key from Resources/Raw/supabase.json.
/// The publishable key is meant to ship inside apps; row-level security decides what it can read.
/// The secret (service_role) key must never be in the app or this repo.
/// </summary>
public sealed record SupabaseSettings(string Url, string PublishableKey)
{
    public const string FileName = "supabase.json";

    public bool IsConfigured =>
        Uri.TryCreate(Url, UriKind.Absolute, out _)
        && !Url.Contains("YOUR-PROJECT-REF", StringComparison.Ordinal)
        && !string.IsNullOrWhiteSpace(PublishableKey)
        && !PublishableKey.StartsWith("YOUR-", StringComparison.Ordinal);

    public static async Task<SupabaseSettings> LoadAsync()
    {
        await using var stream = await FileSystem.OpenAppPackageFileAsync(FileName);
        var settings = await JsonSerializer.DeserializeAsync<SupabaseSettings>(stream);
        return settings ?? throw new InvalidOperationException($"{FileName} is empty.");
    }
}
