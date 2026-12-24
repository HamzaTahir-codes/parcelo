using System.Collections.Concurrent;
using System.Globalization;

namespace Parcelo.Core.Models;

/// <summary>
/// Shows an amount in its own currency with the reader's number format. The symbol comes from the
/// currency (USD is $), the separators and symbol position from the device's culture.
/// </summary>
public static class MoneyFormat
{
    private static readonly ConcurrentDictionary<(string Culture, string Currency), NumberFormatInfo> Formats = new();

    public static string Format(Money money, CultureInfo culture)
    {
        var format = Formats.GetOrAdd((culture.Name, money.Currency), key => Build(culture, key.Currency));
        return money.Amount.ToString("C", format);
    }

    private static NumberFormatInfo Build(CultureInfo culture, string currency)
    {
        var format = (NumberFormatInfo)culture.NumberFormat.Clone();
        format.CurrencyDecimalDigits = 2;
        format.CurrencySymbol = SymbolFor(culture, currency);
        return format;
    }

    private static string SymbolFor(CultureInfo culture, string currency)
    {
        try
        {
            // The device's own currency: use its symbol as is.
            if (!culture.IsNeutralCulture && !string.IsNullOrEmpty(culture.Name)
                && new RegionInfo(culture.Name).ISOCurrencySymbol == currency)
                return culture.NumberFormat.CurrencySymbol;

            foreach (var other in CultureInfo.GetCultures(CultureTypes.SpecificCultures))
            {
                var region = new RegionInfo(other.Name);
                if (region.ISOCurrencySymbol == currency)
                    return region.CurrencySymbol;
            }
        }
        catch (ArgumentException)
        {
            // Invariant or unusual culture: fall through to the code.
        }

        return currency + " ";
    }
}
