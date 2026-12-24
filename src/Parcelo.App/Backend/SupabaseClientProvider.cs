namespace Parcelo.Backend;

/// <summary>
/// The one Supabase client for the app, started on first use so it never slows down app start (P1).
/// Inject this and call <see cref="GetAsync"/>; don't create clients elsewhere.
/// </summary>
public sealed class SupabaseClientProvider
{
    private readonly SecureStorageSessionPersistence _sessions;
    private readonly SemaphoreSlim _gate = new(1, 1);
    private Supabase.Client? _client;
    private SupabaseSettings? _settings;

    public SupabaseClientProvider(SecureStorageSessionPersistence sessions)
    {
        _sessions = sessions;
    }

    public async Task<Supabase.Client> GetAsync()
    {
        if (_client is not null)
            return _client;

        await _gate.WaitAsync();
        try
        {
            if (_client is not null)
                return _client;

            var settings = await SupabaseSettings.LoadAsync();
            if (!settings.IsConfigured)
                throw new InvalidOperationException(
                    $"Supabase isn't set up: put the project URL and publishable key in Resources/Raw/{SupabaseSettings.FileName}.");

            var client = new Supabase.Client(settings.Url, settings.PublishableKey, new Supabase.SupabaseOptions
            {
                AutoRefreshToken = true,
                AutoConnectRealtime = false,
                SessionHandler = _sessions,
            });

            await client.InitializeAsync();
            _settings = settings;
            _client = client;
            return client;
        }
        finally
        {
            _gate.Release();
        }
    }

    /// <summary>The address of a file in a public bucket, such as a product photo. Call after <see cref="GetAsync"/>.</summary>
    public string PublicFileUrl(string bucket, string path)
    {
        if (path.StartsWith("https://", StringComparison.OrdinalIgnoreCase))
            return path;
        var root = (_settings ?? throw new InvalidOperationException("Call GetAsync first.")).Url.TrimEnd('/');
        var escaped = string.Join('/', path.Split('/', StringSplitOptions.RemoveEmptyEntries).Select(Uri.EscapeDataString));
        return $"{root}/storage/v1/object/public/{bucket}/{escaped}";
    }
}
