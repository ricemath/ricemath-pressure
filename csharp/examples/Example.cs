using System.Globalization;
using Ricemath.Pressure;

public static class Example
{
    public static void Run()
    {
        CultureInfo c = CultureInfo.InvariantCulture;

        // Wall thickness of a cylinder: 2 MPa, inner radius 0.5 m, limit 138 MPa, joint efficiency 0.85.
        double t = Pressure.CylinderThicknessHoop(2.0e6, 0.5, 138.0e6, 0.85);
        Console.WriteLine("thickness = " + t.ToString("0.000000", c) + " m");

        // The same call with uncertain numbers: each number has a standard deviation.
        Uncertain u = Pressure.CylinderThicknessHoopUncertain(
            new Measured(2.0e6, 0.1e6), 0.5, 138.0e6, 0.85);
        Console.WriteLine("standard deviation = " + u.StdDev.ToString("0.000000", c) + " m");

        // A wrong input gives a PressureException with the kind, the argument and the reason.
        try
        {
            Pressure.CylinderThicknessHoop(-1.0, 0.5, 138.0e6, 0.85);
        }
        catch (PressureException e)
        {
            Console.WriteLine("error kind = " + e.Kind + ", argument = " + e.Argument);
        }
    }
}
