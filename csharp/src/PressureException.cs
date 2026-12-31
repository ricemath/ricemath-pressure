namespace Ricemath.Pressure;

/// <summary>An error of the library: the kind, the argument and the reason.</summary>
public sealed class PressureException : Exception
{
    /// <summary>Create an error with its kind, argument, reason, native status, line and array index.</summary>
    public PressureException(string kind, string argument, string reason, int status = 0, int index = -1, int line = 0)
        : base(Format(kind, argument, reason, index))
    {
        Kind = kind;
        Argument = argument;
        Reason = reason;
        Status = status;
        Index = index;
        Line = line;
    }

    /// <summary>The name of the error, for example OutOfRange or NotFinite.</summary>
    public string Kind { get; }

    /// <summary>The name of the argument that is wrong, or an empty text.</summary>
    public string Argument { get; }

    /// <summary>A short reason.</summary>
    public string Reason { get; }

    /// <summary>The status number of the C library.</summary>
    public int Status { get; }

    /// <summary>For a config text: the line of the error, else 0.</summary>
    public int Line { get; }

    /// <summary>For an array call: the index of the first wrong row, else -1.</summary>
    public int Index { get; }

    internal static unsafe PressureException From(int status, NDetail* detail, int index = -1)
    {
        return new PressureException(
            ErrorKinds.Name(status),
            Interop.Text(detail->argument, 48),
            Interop.Text(detail->reason, 64),
            status,
            index,
            (int)detail->line);
    }

    private static string Format(string kind, string argument, string reason, int index)
    {
        string text = kind;
        if (argument.Length > 0)
        {
            text += " in " + argument;
        }

        if (reason.Length > 0)
        {
            text += ": " + reason;
        }

        return index >= 0 ? text + " (row " + index + ")" : text;
    }
}
