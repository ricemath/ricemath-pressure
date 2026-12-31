using System.Runtime.CompilerServices;
using System.Text;

namespace Ricemath.Pressure;

/// <summary>One line of <see cref="Settings.Describe"/>.</summary>
public readonly record struct SettingInfo(string Key, double Value, double StdDev, string Unit, string Citation);

/// <summary>The constants of the papers. The parser and the values are those of the C library.</summary>
public sealed unsafe class Settings
{
    private const string Prefix = "RICEMATH_PRESSURE_";
    private static readonly int BlockSize;
    private static readonly int BlockAlign;
    private static Settings? current;
    private readonly byte[] buffer;
    private readonly int offset;

    static Settings()
    {
        nuint size, align;
        Native.SettingsSize(&size);
        Native.SettingsAlign(&align);
        BlockSize = (int)size;
        BlockAlign = (int)align;
    }

    /// <summary>Create settings with the library defaults.</summary>
    public Settings()
    {
        buffer = GC.AllocateArray<byte>(BlockSize + BlockAlign, pinned: true);
        long address = (long)Unsafe.AsPointer(ref buffer[0]);
        offset = (int)((BlockAlign - (address % BlockAlign)) % BlockAlign);
        NDetail d = default;
        Check(Native.SettingsDefault(Block, (nuint)BlockSize, &d), &d, string.Empty);
    }

    /// <summary>The settings that a call uses when it gets none: the defaults, the file that RICEMATH_CONFIG names, then the variables.</summary>
    public static Settings Current
    {
        get
        {
            if (current is null)
            {
                Settings s = new();
                string? path = Environment.GetEnvironmentVariable("RICEMATH_CONFIG");
                if (!string.IsNullOrEmpty(path))
                {
                    s.ApplyFile(path);
                }

                s.ApplyEnv();
                current = s;
            }

            return current;
        }
    }

    private void* Block => (byte*)Unsafe.AsPointer(ref buffer[0]) + offset;

    /// <summary>Set the settings that a call uses when it gets none.</summary>
    public static void SetDefault(Settings settings)
    {
        current = settings ?? throw new ArgumentNullException(nameof(settings));
    }

    /// <summary>The defaults, then the .yml file.</summary>
    public static Settings FromFile(string path)
    {
        Settings s = new();
        s.ApplyFile(path);
        return s;
    }

    /// <summary>The defaults, then the variables RICEMATH_PRESSURE_*.</summary>
    public static Settings FromEnv(IDictionary<string, string>? environment = null)
    {
        Settings s = new();
        s.ApplyEnv(environment);
        return s;
    }

    internal static void Check(Settings? settings)
    {
        // No formula reads a setting yet. The argument is accepted, so a program does not change when one does.
        _ = settings;
    }

    /// <summary>Apply config text read from a file, returning the number of entries applied.</summary>
    public int ApplyFile(string path) => ApplyYaml(File.ReadAllBytes(path));

    /// <summary>Apply YAML config text, returning the number of entries applied.</summary>
    public int ApplyYaml(string text) => ApplyYaml(Encoding.UTF8.GetBytes(text));

    /// <summary>Apply UTF-8 YAML config bytes, returning the number of entries applied.</summary>
    public int ApplyYaml(byte[] text)
    {
        nuint applied;
        NDetail d = default;
        fixed (byte* t = Pin(text))
        {
            Check(Native.SettingsApplyYaml(Block, t, (nuint)text.Length, &applied, &d), &d, string.Empty);
        }

        return (int)applied;
    }

    /// <summary>Apply environment config text, returning the number of entries applied.</summary>
    public int ApplyEnvText(string text)
    {
        byte[] data = Encoding.UTF8.GetBytes(text);
        nuint applied;
        NDetail d = default;
        fixed (byte* t = Pin(data))
        {
            Check(Native.SettingsApplyEnvText(Block, t, (nuint)data.Length, &applied, &d), &d, string.Empty);
        }

        return (int)applied;
    }

    /// <summary>Apply each variable RICEMATH_PRESSURE_*, in the order of their names.</summary>
    public int ApplyEnv(IDictionary<string, string>? environment = null)
    {
        Dictionary<string, string> all = new(StringComparer.Ordinal);
        if (environment is null)
        {
            foreach (System.Collections.DictionaryEntry e in Environment.GetEnvironmentVariables())
            {
                all[(string)e.Key] = (string?)e.Value ?? string.Empty;
            }
        }
        else
        {
            foreach (KeyValuePair<string, string> e in environment)
            {
                all[e.Key] = e.Value;
            }
        }

        int count = 0;
        foreach (string name in all.Keys.Where(n => n.StartsWith(Prefix, StringComparison.Ordinal)).OrderBy(n => n, StringComparer.Ordinal))
        {
            byte[] n = Encoding.UTF8.GetBytes(name);
            byte[] v = Encoding.UTF8.GetBytes(all[name]);
            int flag;
            NDetail d = default;
            fixed (byte* np = Pin(n), vp = Pin(v))
            {
                Check(Native.SettingsApplyEnvVar(Block, np, (nuint)n.Length, vp, (nuint)v.Length, &flag, &d), &d, name);
            }

            count += flag;
        }

        return count;
    }

    /// <summary>The value and the standard deviation of a key.</summary>
    public Measured Get(string key)
    {
        byte[] k = Encoding.UTF8.GetBytes(key);
        NMeasured m;
        NDetail d = default;
        fixed (byte* kp = Pin(k))
        {
            Check(Native.SettingsGet(Block, kp, (nuint)k.Length, &m, &d), &d, key);
        }

        return new Measured(m.value, m.std_dev);
    }

    /// <summary>Set a number and its standard deviation. For a key that ends with _sd the number is the standard deviation.</summary>
    public void Set(string key, double value, double stdDev = 0.0)
    {
        byte[] k = Encoding.UTF8.GetBytes(key);
        NDetail d = default;
        fixed (byte* kp = Pin(k))
        {
            Check(Native.SettingsSet(Block, kp, (nuint)k.Length, value, stdDev, &d), &d, key);
        }
    }

    /// <summary>Set a number to the exact fraction numerator / denominator.</summary>
    public void SetFraction(string key, long numerator, long denominator)
    {
        byte[] k = Encoding.UTF8.GetBytes(key);
        NDetail d = default;
        fixed (byte* kp = Pin(k))
        {
            Check(Native.SettingsSetFraction(Block, kp, (nuint)k.Length, numerator, denominator, &d), &d, key);
        }
    }

    /// <summary>Choose a named set (for example codata2022) for a group of constants.</summary>
    public void SetNamed(string key, string setName)
    {
        byte[] k = Encoding.UTF8.GetBytes(key);
        byte[] s = Encoding.UTF8.GetBytes(setName);
        NDetail d = default;
        fixed (byte* kp = Pin(k), sp = Pin(s))
        {
            Check(Native.SettingsSetNamed(Block, kp, (nuint)k.Length, sp, (nuint)s.Length, &d), &d, key);
        }
    }

    /// <summary>Check that each value is finite and in its range.</summary>
    public void Validate()
    {
        NDetail d = default;
        Check(Native.SettingsValidate(Block, &d), &d, string.Empty);
    }

    /// <summary>The settings as config text (YAML).</summary>
    public string Yaml()
    {
        return Grow((byte* b, nuint cap, nuint* needed, NDetail* d) => Native.SettingsYaml(Block, b, cap, needed, d), string.Empty);
    }

    /// <summary>FNV-1a (64 bit) of the config text. It is not a security hash.</summary>
    public ulong Fingerprint()
    {
        ulong result;
        NDetail d = default;
        Check(Native.SettingsFingerprint(Block, &result, &d), &d, string.Empty);
        return result;
    }

    /// <summary>An independent copy.</summary>
    public Settings Copy()
    {
        Settings other = new();
        Buffer.BlockCopy(buffer, offset, other.buffer, other.offset, BlockSize);
        return other;
    }

    /// <summary>For each entry of the table of the C library: the key, the value and standard deviation (not a number for a named set), the unit and the citation.</summary>
    public IReadOnlyList<SettingInfo> Describe()
    {
        nuint count;
        Native.SettingsInfoCount(&count);
        List<SettingInfo> list = new();
        for (nuint i = 0; i < count; i++)
        {
            nuint index = i;
            string key = Info(index, 0);
            Measured m;
            try
            {
                m = Get(key);
            }
            catch (PressureException e) when (e.Kind == "UnknownKey")
            {
                m = new Measured(double.NaN, double.NaN); // The name of a set of constants, not one number.
            }

            list.Add(new SettingInfo(key, m.Value, m.StdDev, Info(index, 1), Info(index, 2)));
        }

        return list;
    }

    /// <summary>The text of <see cref="Describe"/>.</summary>
    public string DescribeText()
    {
        StringBuilder sb = new();
        foreach (SettingInfo i in Describe())
        {
            sb.Append(i.Key).Append(" = ").Append(i.Value.ToString("R", System.Globalization.CultureInfo.InvariantCulture))
                .Append(" (standard deviation ").Append(i.StdDev.ToString("R", System.Globalization.CultureInfo.InvariantCulture))
                .Append(") ").Append(i.Unit).Append('\n').Append("  citation: ").Append(i.Citation).Append('\n');
        }

        return sb.ToString();
    }

    private static byte[] Pin(byte[] data) => data.Length == 0 ? new byte[1] : data;

    private static void Check(int status, NDetail* d, string key)
    {
        if (status == 0)
        {
            return;
        }

        PressureException e = PressureException.From(status, d);
        if (e.Argument.Length == 0 && key.Length > 0)
        {
            throw new PressureException(e.Kind, key, e.Reason, e.Status, -1, e.Line);
        }

        throw e;
    }

    private string Info(nuint index, int field)
    {
        return Grow((byte* b, nuint cap, nuint* needed, NDetail* d) => Native.SettingsInfo(index, field, b, cap, needed, d), string.Empty);
    }

    private delegate int TextCall(byte* buffer, nuint cap, nuint* needed, NDetail* detail);

    private static string Grow(TextCall call, string key)
    {
        int cap = 8192;
        while (true)
        {
            byte[] b = new byte[cap];
            nuint needed;
            NDetail d = default;
            int status;
            fixed (byte* p = b)
            {
                status = call(p, (nuint)cap, &needed, &d);
            }

            if (status == 0)
            {
                int end = Array.IndexOf(b, (byte)0);
                return Encoding.UTF8.GetString(b, 0, end < 0 ? b.Length : end);
            }

            if (status != 102)
            {
                Check(status, &d, key);
            }

            cap = Math.Max((int)needed + 1, cap * 2);
        }
    }
}
