using System.Reflection;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Text;

namespace Ricemath.Pressure;

internal static unsafe class Interop
{
    private const string LibraryName = "ricemath_pressure_capi";

    [ModuleInitializer]
    internal static void Init()
    {
        NativeLibrary.SetDllImportResolver(typeof(Interop).Assembly, Resolve);
    }

    private static IntPtr Resolve(string name, Assembly assembly, DllImportSearchPath? path)
    {
        if (name != LibraryName)
        {
            return IntPtr.Zero;
        }

        string? given = Environment.GetEnvironmentVariable("RICEMATH_PRESSURE_LIB");
        if (!string.IsNullOrEmpty(given))
        {
            return NativeLibrary.Load(given);
        }

        string file = OperatingSystem.IsWindows() ? "ricemath_pressure_capi.dll"
            : OperatingSystem.IsMacOS() ? "libricemath_pressure_capi.dylib" : "libricemath_pressure_capi.so";
        string local = Path.Combine(AppContext.BaseDirectory, file);
        return NativeLibrary.Load(File.Exists(local) ? local : file);
    }

    internal static string Text(byte* p, int max)
    {
        int n = 0;
        while (n < max && p[n] != 0)
        {
            n++;
        }

        return Encoding.UTF8.GetString(p, n);
    }

    internal static Uncertain Result(NUncertain* o)
    {
        return new Uncertain(o->value, o->std_dev, (WarningKind)o->warning_kind, Text(o->warning_input, 48));
    }

    internal static Uncertain Field(NField* o)
    {
        return new Uncertain(o->value, o->std_dev, (WarningKind)o->warning_kind, Text(o->warning_input, 48));
    }

    internal static double[]? Flatten(double[,]? m, int n)
    {
        if (m is null)
        {
            return null;
        }

        if (m.GetLength(0) != n || m.GetLength(1) != n)
        {
            throw new ArgumentException("correlation must be " + n + " x " + n);
        }

        double[] flat = new double[n * n];
        for (int i = 0; i < n; i++)
        {
            for (int j = 0; j < n; j++)
            {
                flat[(i * n) + j] = m[i, j];
            }
        }

        return flat;
    }

    internal static void CheckLengths(double[] a, int n)
    {
        if (a.Length != n)
        {
            throw new ArgumentException("expected " + n + " numbers, got " + a.Length);
        }
    }

    internal static void CheckLengths(double[] a, double[] b, int n)
    {
        CheckLengths(a, n);
        CheckLengths(b, n);
    }

    internal static void CheckLengths(double[] first, int n, params double[][] others)
    {
        foreach (double[] o in others)
        {
            if (o.Length != n)
            {
                throw new ArgumentException("the arrays have not the same length");
            }
        }
    }

    internal static double[][] Rows(double* g, int rows, int n)
    {
        double[][] result = new double[rows][];
        for (int r = 0; r < rows; r++)
        {
            result[r] = new double[n];
            for (int i = 0; i < n; i++)
            {
                result[r][i] = g[(r * n) + i];
            }
        }

        return result;
    }
}
