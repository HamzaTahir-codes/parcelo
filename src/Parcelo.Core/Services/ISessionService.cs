namespace Parcelo.Core.Services;

public interface ISessionService
{
    /// <summary>
    /// Makes sure someone is signed in, starting a guest session if needed (S1: browse and fill a cart
    /// without an account). False if no session could be started.
    /// </summary>
    Task<bool> EnsureSessionAsync(CancellationToken cancellationToken = default);
}
