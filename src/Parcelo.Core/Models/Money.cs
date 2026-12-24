namespace Parcelo.Core.Models;

/// <summary>
/// An amount in one currency. Launch is Europe and the US (docs/decisions.md), so currency is
/// always carried with the amount and never assumed.
/// </summary>
public readonly record struct Money
{
    public Money(decimal amount, string currency)
    {
        if (string.IsNullOrWhiteSpace(currency) || currency.Length != 3)
            throw new ArgumentException("Currency must be a 3-letter ISO 4217 code.", nameof(currency));

        Amount = amount;
        Currency = currency.ToUpperInvariant();
    }

    public decimal Amount { get; }

    /// <summary>ISO 4217 code, for example USD or EUR.</summary>
    public string Currency { get; }

    public static Money Zero(string currency) => new(0m, currency);

    public static Money operator +(Money a, Money b) => new(a.Amount + Same(a, b).Amount, a.Currency);

    public static Money operator -(Money a, Money b) => new(a.Amount - Same(a, b).Amount, a.Currency);

    public static Money operator *(Money a, decimal factor) => new(a.Amount * factor, a.Currency);

    /// <summary>Rounds to cents, half away from zero, as shoppers expect on receipts.</summary>
    public Money Round() => new(Math.Round(Amount, 2, MidpointRounding.AwayFromZero), Currency);

    /// <summary>For people: the currency's own symbol with the device's number format, for example $89.00 or 89,00 €.</summary>
    public string Display() => MoneyFormat.Format(this, System.Globalization.CultureInfo.CurrentCulture);

    public override string ToString() => $"{Amount:0.00} {Currency}";

    private static Money Same(Money a, Money b) =>
        a.Currency == b.Currency
            ? b
            : throw new InvalidOperationException($"Can't combine {a.Currency} with {b.Currency}.");
}
