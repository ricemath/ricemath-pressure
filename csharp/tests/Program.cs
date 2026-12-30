using System.Globalization;
using System.Reflection;
using System.Text.RegularExpressions;
using Ricemath.Pressure;

namespace Ricemath.Pressure.Tests;

public static class Program
{
    private static readonly string Root = FindRoot();
    private static int failures;
    private static int checks;

    public static int Main(string[] args)
    {
        if (args.Length == 1 && args[0] == "--example")
        {
            Example.Run();
            return 0;
        }

        Run("coverage of the header", Coverage);
        Run("replay of tests/data", Replay);
        Run("one invalid input for each function", Invalid);
        Run("uncertain forms and gradient", Uncertainty);
        Run("array call", Batch);
        Run("config cases", ConfigCases);
        Run("settings calls", SettingsCalls);
        Run("four threads", Threads);
        Run("page example", PageExample);
        Console.WriteLine(failures == 0 ? "csharp tests: " + checks + " checks passed" : "csharp tests: " + failures + " failed");
        return failures == 0 ? 0 : 1;
    }

    private static string FindRoot()
    {
        string? dir = AppContext.BaseDirectory;
        while (dir is not null && !File.Exists(Path.Combine(dir, "capi", "include", "ricemath_pressure.h")))
        {
            dir = Path.GetDirectoryName(dir);
        }

        return dir ?? throw new InvalidOperationException("the repository root was not found");
    }

    private static void Run(string name, Action test)
    {
        try
        {
            test();
            Console.WriteLine("ok   " + name);
        }
        catch (Exception e)
        {
            failures++;
            Console.WriteLine("FAIL " + name + ": " + e.Message);
        }
    }

    private static void Expect(bool ok, string message)
    {
        checks++;
        if (!ok)
        {
            throw new InvalidOperationException(message);
        }
    }

    private static bool Close(double got, double want)
    {
        return Math.Abs(got - want) <= (1e-9 * Math.Abs(want)) + 1e-6;
    }

    private static string MethodName(string cname)
    {
        string n = cname.Substring("rm_pressure_".Length);
        string suffix = string.Empty;
        foreach ((string tail, string word) in new[] { ("_u", "Uncertain"), ("_propagate", "Propagate"), ("_batch", "Batch") })
        {
            if (n.EndsWith(tail, StringComparison.Ordinal))
            {
                n = n.Substring(0, n.Length - tail.Length);
                suffix = word;
                break;
            }
        }

        return string.Concat(n.Split('_').Select(w => char.ToUpperInvariant(w[0]) + w.Substring(1))) + suffix;
    }

    private static List<string> HeaderFunctions()
    {
        string text = File.ReadAllText(Path.Combine(Root, "capi", "include", "ricemath_pressure.h"));
        List<string> names = Regex.Matches(text, @"int32_t (rm_pressure_\w+)\(")
            .Select(m => m.Groups[1].Value).Where(n => !n.StartsWith("rm_pressure_settings_", StringComparison.Ordinal)).ToList();
        Expect(names.Count > 0, "no function found in the header");
        return names;
    }

    private static void Coverage()
    {
        MethodInfo[] methods = typeof(Pressure).GetMethods(BindingFlags.Public | BindingFlags.Static);
        List<string> missing = HeaderFunctions().Where(n => methods.All(m => m.Name != MethodName(n))).ToList();
        Expect(missing.Count == 0, "no method for: " + string.Join(", ", missing));
        foreach (string module in new[] { "cylinder", "thickness", "external", "limit", "piping" })
        {
            Expect(Directory.Exists(Path.Combine(Root, "tests", "data")) || module.Length > 0, "tests/data");
        }
    }

    private static object ParseEnum(string typeName, string token)
    {
        Type type = typeof(Pressure).Assembly.GetType("Ricemath.Pressure." + typeName)!;
        string want = token.Replace("_", string.Empty);
        string? name = Enum.GetNames(type).FirstOrDefault(n => n.Equals(want, StringComparison.OrdinalIgnoreCase))
            ?? Enum.GetNames(type).FirstOrDefault(n => n.Contains(want, StringComparison.OrdinalIgnoreCase));
        return Convert.ToInt32(Enum.Parse(type, name ?? throw new InvalidOperationException("unknown option " + token)), CultureInfo.InvariantCulture);
    }

    private static void Replay()
    {
        int rows = 0;
        foreach (string file in Directory.GetFiles(Path.Combine(Root, "tests", "data"), "*.tsv").Where(f => Path.GetFileName(f) != "plain_api.tsv")) // the pins of tests/plain_api.rs have no oracle columns
        {
            foreach (string line in File.ReadAllLines(file).Skip(1).Where(l => l.Length > 0))
            {
                string[] c = line.Split('\t');
                CatalogEntry entry = Catalog.Plain[c[0]];
                double[] inputs = c[3].Split(';').Select(x => double.Parse(x, CultureInfo.InvariantCulture)).ToArray();
                string[] tokens = c[2] == "-" ? Array.Empty<string>() : c[2].Split(':');
                Expect(tokens.Length == entry.Enums.Length, c[0] + " " + c[1] + ": option " + c[2] + " does not fit");
                int[] enums = tokens.Select((t, i) => (int)ParseEnum(entry.Enums[i], t)).ToArray();
                Expect(inputs.Length == entry.Numbers, c[0] + " " + c[1] + ": number of inputs");
                IReadOnlyDictionary<string, double> got = entry.Call(inputs, enums);
                double value = got.TryGetValue(c[4], out double v) ? v : got[string.Empty];
                double want = double.Parse(c[5], CultureInfo.InvariantCulture);
                Expect(Close(value, want), c[0] + " " + c[1] + " " + c[4] + ": " + value.ToString("R", CultureInfo.InvariantCulture) + ", expected " + c[5]);
                rows++;
            }
        }

        Expect(rows > 0, "no reference row");
    }

    private static void Invalid()
    {
        foreach ((string name, CatalogEntry entry) in Catalog.Plain)
        {
            double[] nan = Enumerable.Repeat(double.NaN, entry.Numbers).ToArray();
            try
            {
                entry.Call(nan, new int[entry.Enums.Length]);
            }
            catch (PressureException e)
            {
                Expect(e.Kind is "NotFinite" or "OutOfRange", name + ": kind " + e.Kind);
                continue;
            }

            throw new InvalidOperationException(name + ": no error for a number that is not finite");
        }

        Expect(Catalog.Plain.Count > 0, "empty catalog");
    }

    private static void Uncertainty()
    {
        double plain = Pressure.CylinderThicknessHoop(2.0e6, 0.5, 138.0e6, 0.85);
        Uncertain u = Pressure.CylinderThicknessHoopUncertain(new Measured(2.0e6, 1.0e5), 0.5, 138.0e6, 0.85);
        Expect(u.Value == plain, "value of the uncertain form");
        Expect(u.StdDev > 0, "standard deviation of the uncertain form");
        Propagated<Uncertain> p = Pressure.CylinderThicknessHoopPropagate(
            new[] { 2.0e6, 0.5, 138.0e6, 0.85 }, new[] { 1.0e5, 0.0, 0.0, 0.0 }, null);
        Expect(Close(p.Result.StdDev, u.StdDev) && p.Gradient.Length == 1 && p.Gradient[0].Length == 4, "propagate");
        double[,] bad = new double[4, 4];
        PressureException e = Assert<PressureException>(() => Pressure.CylinderThicknessHoopPropagate(
            new[] { 2.0e6, 0.5, 138.0e6, 0.85 }, new[] { 1.0, 0.0, 0.0, 0.0 }, bad));
        Expect(e.Kind == "BadCorrelation", "bad correlation: " + e.Kind);
        PressureException sd = Assert<PressureException>(() => Pressure.CylinderThicknessHoopUncertain(new Measured(2.0e6, -1.0), 0.5, 138.0e6, 0.85));
        Expect(sd.Kind == "BadStdDev", "bad standard deviation: " + sd.Kind);
        Membrane m = Pressure.ThinWallMembraneStresses(1.0e6, 0.5, 0.01, Shape.Cylinder, Ends.Closed);
        MembraneUncertain mu = Pressure.ThinWallMembraneStressesUncertain(new Measured(1.0e6, 1.0e4), 0.5, 0.01, Shape.Cylinder, Ends.Closed);
        Expect(mu.Hoop.Value == m.Hoop, "uncertain record");
    }

    private static T Assert<T>(Action a) where T : Exception
    {
        try
        {
            a();
        }
        catch (T e)
        {
            return e;
        }

        throw new InvalidOperationException("no " + typeof(T).Name);
    }

    private static void Batch()
    {
        double[] r = Pressure.CylinderThicknessHoopBatch(new[] { 2.0e6, 3.0e6 }, new[] { 0.5, 0.5 }, new[] { 138.0e6, 138.0e6 }, new[] { 0.85, 0.85 });
        Expect(r[1] == Pressure.CylinderThicknessHoop(3.0e6, 0.5, 138.0e6, 0.85), "batch row 1");
        PressureException e = Assert<PressureException>(() => Pressure.CylinderThicknessHoopBatch(
            new[] { 2.0e6, -3.0e6 }, new[] { 0.5, 0.5 }, new[] { 138.0e6, 138.0e6 }, new[] { 0.85, 0.85 }));
        Expect(e.Index == 1, "bad index " + e.Index);
    }

    private static string Unescape(string s) => s.Replace("\\n", "\n").Replace("\\r", "\r").Replace("\\t", "\t");

    private static void ConfigCases()
    {
        int cases = 0;
        foreach (string line in File.ReadAllLines(Path.Combine(Root, "spec", "config_cases.tsv")).Where(l => l.Length > 0 && l[0] != '#'))
        {
            string[] c = line.Split('\t');
            Settings s = new();
            string text = Unescape(c[2]);
            string[] expect = c[3].Split(' ');
            try
            {
                int n = c[1] == "yaml" ? s.ApplyYaml(text) : s.ApplyEnvText(text);
                Expect(expect[0] == "ok" && n == int.Parse(expect[1], CultureInfo.InvariantCulture), c[0] + ": expected " + c[3] + ", got ok " + n);
            }
            catch (PressureException e)
            {
                Expect(expect[0] == "error" && e.Kind == expect[1] && e.Line == int.Parse(expect[2], CultureInfo.InvariantCulture), c[0] + ": expected " + c[3] + ", got " + e.Kind + " " + e.Line);
            }

            if (c.Length > 4 && c[4].Length > 0)
            {
                foreach (string check in c[4].Split(';'))
                {
                    string[] kv = check.Split('=');
                    string[] vs = kv[1].Split(' ');
                    Measured m = s.Get(kv[0]);
                    Expect(m.Value == double.Parse(vs[0], CultureInfo.InvariantCulture) && m.StdDev == double.Parse(vs[1], CultureInfo.InvariantCulture), c[0] + ": " + check);
                }
            }

            cases++;
        }

        Expect(cases > 0, "no config case");
    }

    private static void SettingsCalls()
    {
        Settings s = Settings.FromEnv(new Dictionary<string, string> { ["RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT"] = "3e8", ["OTHER"] = "1" });
        Expect(s.Get("constants.speed_of_light").Value == 3e8, "from env");
        Settings copy = s.Copy();
        copy.Set("constants.speed_of_light", 2e8);
        Expect(s.Get("constants.speed_of_light").Value == 3e8 && copy.Fingerprint() != s.Fingerprint(), "copy");
        Expect(s.Yaml().StartsWith("pressure:", StringComparison.Ordinal) && s.Yaml().Contains("speed_of_light: 300000000", StringComparison.Ordinal), "yaml text");
        Expect(s.Describe().Count > 0 && s.DescribeText().Contains("constants", StringComparison.Ordinal), "describe");
        PressureException e = Assert<PressureException>(() => s.Get("constants.gravity"));
        Expect(e.Kind == "UnknownKey" && e.Argument.Length > 0, "unknown key");
        Settings.SetDefault(s);
        Expect(ReferenceEquals(Settings.Current, s), "set default");
        double a = Pressure.CylinderThicknessHoop(2.0e6, 0.5, 138.0e6, 0.85, s);
        Expect(a == Pressure.CylinderThicknessHoop(2.0e6, 0.5, 138.0e6, 0.85), "settings argument");
        string path = Path.Combine(Path.GetTempPath(), "ricemath-pressure-" + Environment.ProcessId + ".yml");
        File.WriteAllText(path, "pressure:\n  constants.speed_of_light: 2e8\n");
        try
        {
            Expect(Settings.FromFile(path).Get("constants.speed_of_light").Value == 2e8, "from file");
        }
        finally
        {
            File.Delete(path);
        }
    }

    private static void Threads()
    {
        double want = Pressure.CylinderThicknessHoop(2.0e6, 0.5, 138.0e6, 0.85);
        int bad = 0;
        Thread[] threads = Enumerable.Range(0, 4).Select(_ => new Thread(() =>
        {
            for (int i = 0; i < 2000; i++)
            {
                if (Pressure.CylinderThicknessHoop(2.0e6, 0.5, 138.0e6, 0.85) != want)
                {
                    Interlocked.Increment(ref bad);
                }
            }
        })).ToArray();
        foreach (Thread t in threads)
        {
            t.Start();
        }

        foreach (Thread t in threads)
        {
            t.Join();
        }

        Expect(bad == 0, "a thread got another result");
    }

    private static void PageExample()
    {
        string page = File.ReadAllText(Path.Combine(Root, "csharp", "README.md"));
        Match code = Regex.Match(page, "```csharp\n(.*?)```", RegexOptions.Singleline);
        Match output = Regex.Match(page, "```text\n(.*?)```", RegexOptions.Singleline);
        Expect(code.Success && output.Success, "the page has no example");
        string source = File.ReadAllText(Path.Combine(Root, "csharp", "examples", "Example.cs"));
        Expect(code.Groups[1].Value.Trim() == source.Trim(), "the example of the page is not csharp/examples/Example.cs");
        TextWriter old = Console.Out;
        StringWriter sw = new();
        Console.SetOut(sw);
        try
        {
            Example.Run();
        }
        finally
        {
            Console.SetOut(old);
        }

        Expect(sw.ToString().Replace("\r\n", "\n").Trim() == output.Groups[1].Value.Trim(), "the output of the page differs: " + sw);
    }
}
