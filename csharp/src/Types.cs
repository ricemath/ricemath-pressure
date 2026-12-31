namespace Ricemath.Pressure;

/// <summary>A number with its standard deviation.</summary>
public readonly record struct Measured(double Value, double StdDev)
{
    /// <summary>Convert a plain value to an exact measured value.</summary>
    public static implicit operator Measured(double value) => new(value, 0.0);
}

/// <summary>An uncertain result: the value, the standard deviation and a warning.</summary>
public readonly record struct Uncertain(double Value, double StdDev, WarningKind Warning, string WarningInput);

/// <summary>A result with its gradient: one row for each output, one number for each input.</summary>
public readonly record struct Propagated<T>(T Result, double[][] Gradient);

/// <summary>One entry of <see cref="Catalog.Plain"/>.</summary>
public sealed record CatalogEntry(int Numbers, string[] Enums, Func<double[], int[], IReadOnlyDictionary<string, double>> Call);

/// <summary>The functions available through the binding.</summary>
public static partial class Catalog
{
}
