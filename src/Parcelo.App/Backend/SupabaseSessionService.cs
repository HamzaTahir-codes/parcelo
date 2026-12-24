using System.Diagnostics;
using Parcelo.Core.Services;

namespace Parcelo.Backend;

/// <summary>
/// S1: guests browse and fill a cart without an account, using Supabase anonymous sign-in. Turn it on in
/// the dashboard: Authentication, Sign In / Providers, "Allow anonymous sign-ins". Signing up later keeps the cart.
/// </summary>
public sealed class SupabaseSessionService(SupabaseClientProvider supabase) : ISessionService
{
    private readonly SemaphoreSlim _gate = new(1, 1);

    public async Task<bool> EnsureSessionAsync(CancellationToken cancellationToken = default)
    {
        var client = await supabase.GetAsync();
        if (client.Auth.CurrentSession is not null)
            return true;

        await _gate.WaitAsync(cancellationToken);
        try
        {
            if (client.Auth.CurrentSession is not null)
                return true;
            var session = await client.Auth.SignInAnonymously(new Supabase.Gotrue.SignInAnonymouslyOptions());
            return session is not null;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            Debug.WriteLine(ex);
            return false;
        }
        finally
        {
            _gate.Release();
        }
    }
}
