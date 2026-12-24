namespace Parcelo.Core.Services;

public interface ICartService
{
    /// <summary>
    /// Adds (positive) or takes away (negative, for Undo) and returns the new quantity; 0 means removed.
    /// Needs a session (a guest one is fine).
    /// </summary>
    Task<int> ChangeQuantityAsync(Guid variantId, int change, CancellationToken cancellationToken = default);
}
