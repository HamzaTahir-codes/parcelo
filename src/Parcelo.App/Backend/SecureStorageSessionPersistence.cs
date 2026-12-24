using System.Text.Json;
using Supabase.Gotrue;
using Supabase.Gotrue.Interfaces;

namespace Parcelo.Backend;

/// <summary>Keeps the signed-in session in the platform's secure storage (Keystore on Android).</summary>
public sealed class SecureStorageSessionPersistence : IGotrueSessionPersistence<Session>
{
    private const string Key = "parcelo.supabase.session";

    public void SaveSession(Session session) =>
        SecureStorage.Default.SetAsync(Key, JsonSerializer.Serialize(session)).GetAwaiter().GetResult();

    public void DestroySession() => SecureStorage.Default.Remove(Key);

    public Session? LoadSession()
    {
        var json = SecureStorage.Default.GetAsync(Key).GetAwaiter().GetResult();
        return json is null ? null : JsonSerializer.Deserialize<Session>(json);
    }

    public Task SaveSessionAsync(Session session, CancellationToken cancellationToken = default) =>
        SecureStorage.Default.SetAsync(Key, JsonSerializer.Serialize(session));

    public Task DestroySessionAsync(CancellationToken cancellationToken = default)
    {
        SecureStorage.Default.Remove(Key);
        return Task.CompletedTask;
    }

    public async Task<Session?> LoadSessionAsync(CancellationToken cancellationToken = default)
    {
        var json = await SecureStorage.Default.GetAsync(Key);
        return json is null ? null : JsonSerializer.Deserialize<Session>(json);
    }
}
