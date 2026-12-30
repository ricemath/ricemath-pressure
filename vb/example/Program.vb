Imports System.Globalization
Imports Ricemath.Pressure

Module Program
    Sub Main()
        Dim c As CultureInfo = CultureInfo.InvariantCulture

        ' Wall thickness of a cylinder: 2 MPa, inner radius 0.5 m, limit 138 MPa, joint efficiency 0.85.
        Dim t As Double = Pressure.CylinderThicknessHoop(2.0E6, 0.5, 138.0E6, 0.85)
        Console.WriteLine("thickness = " & t.ToString("0.000000", c) & " m")

        ' The same call with a measured number: it has a standard deviation.
        Dim u As Uncertain = Pressure.CylinderThicknessHoopUncertain(
            New Measured(2.0E6, 0.1E6), 0.5, 138.0E6, 0.85)
        Console.WriteLine("standard deviation = " & u.StdDev.ToString("0.000000", c) & " m")

        ' A wrong input throws a PressureException with the kind and the argument.
        Try
            Pressure.CylinderThicknessHoop(-1.0, 0.5, 138.0E6, 0.85)
        Catch e As PressureException
            Console.WriteLine("error kind = " & e.Kind & ", argument = " & e.Argument)
        End Try
    End Sub
End Module
