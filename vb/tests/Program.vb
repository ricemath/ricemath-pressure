Imports System.Globalization
Imports System.IO
Imports System.Reflection
Imports System.Text.RegularExpressions
Imports Ricemath.Pressure

Module Program
    Private failures As Integer
    Private checks As Integer

    Function Main(args As String()) As Integer
        Run("number call", AddressOf NumberCall)
        Run("array call", AddressOf ArrayCall)
        Run("record call", AddressOf RecordCall)
        Run("measured call", AddressOf MeasuredCall)
        Run("rejected input", AddressOf RejectedInput)
        Run("replay of tests/data", AddressOf Replay)
        Run("functions of the page", AddressOf PageFunctions)
        If failures = 0 Then
            Console.WriteLine("vb tests: " & checks & " checks passed")
            Return 0
        End If
        Console.WriteLine("vb tests: " & failures & " failed")
        Return 1
    End Function

    Private Sub Run(name As String, test As Action)
        Try
            test()
            Console.WriteLine("ok   " & name)
        Catch e As Exception
            failures += 1
            Console.WriteLine("FAIL " & name & ": " & e.Message)
        End Try
    End Sub

    Private Sub Expect(ok As Boolean, message As String)
        checks += 1
        If Not ok Then Throw New InvalidOperationException(message)
    End Sub

    Private Function Close(got As Double, want As Double) As Boolean
        Return Math.Abs(got - want) <= 1.0E-9 * Math.Abs(want) + 0.000001
    End Function

    Private Function FindRoot() As String
        Dim dir As String = AppContext.BaseDirectory
        While dir IsNot Nothing AndAlso Not File.Exists(Path.Combine(dir, "capi", "include", "ricemath_pressure.h"))
            dir = Path.GetDirectoryName(dir)
        End While
        If dir Is Nothing Then Throw New InvalidOperationException("the repository root was not found")
        Return dir
    End Function

    Private Sub NumberCall()
        Dim t As Double = Pressure.CylinderThicknessHoop(2.0E6, 0.5, 138.0E6, 0.85)
        Expect(Close(t, 0.0085985), "thickness " & t.ToString("R", CultureInfo.InvariantCulture))
    End Sub

    Private Sub ArrayCall()
        Dim r As Double() = Pressure.CylinderThicknessHoopBatch(
            New Double() {2.0E6, 3.0E6}, New Double() {0.5, 0.5}, New Double() {138.0E6, 138.0E6}, New Double() {0.85, 0.85})
        Expect(r.Length = 2, "length of the array result")
        Expect(r(1) = Pressure.CylinderThicknessHoop(3.0E6, 0.5, 138.0E6, 0.85), "array row 1")
    End Sub

    Private Sub RecordCall()
        Dim m As Membrane = Pressure.ThinWallMembraneStresses(1.0E6, 0.5, 0.01, Shape.Cylinder, Ends.Closed)
        Expect(Close(m.Hoop, 1.0E6 * 0.5 / 0.01), "hoop stress of the structure")
        Expect(Close(m.Axial, 1.0E6 * 0.5 / (2.0 * 0.01)), "axial stress of the structure")
    End Sub

    Private Sub MeasuredCall()
        Dim plain As Double = Pressure.CylinderThicknessHoop(2.0E6, 0.5, 138.0E6, 0.85)
        Dim u As Uncertain = Pressure.CylinderThicknessHoopUncertain(New Measured(2.0E6, 100000.0), 0.5, 138.0E6, 0.85)
        Expect(u.Value = plain, "value of the measured call")
        ' First-order check: the slope of the plain call times the standard deviation of the input.
        Dim slope As Double = (Pressure.CylinderThicknessHoop(2.0E6 + 1000.0, 0.5, 138.0E6, 0.85) -
                               Pressure.CylinderThicknessHoop(2.0E6 - 1000.0, 0.5, 138.0E6, 0.85)) / 2000.0
        Expect(Math.Abs(u.StdDev - Math.Abs(slope) * 100000.0) <= 1.0E-4 * u.StdDev, "standard deviation " & u.StdDev.ToString("R", CultureInfo.InvariantCulture))
    End Sub

    Private Sub RejectedInput()
        Dim caught As PressureException = Nothing
        Try
            Pressure.CylinderThicknessHoop(-1.0, 0.5, 138.0E6, 0.85)
        Catch e As PressureException
            caught = e
        End Try
        Expect(caught IsNot Nothing, "no exception for a rejected input")
        Expect(caught.Kind = "OutOfRange", "kind " & caught.Kind)
        Expect(caught.Argument = "p", "argument " & caught.Argument)
    End Sub

    Private Sub Replay()
        Dim rows As Integer = 0
        For Each tsv As String In Directory.GetFiles(Path.Combine(FindRoot(), "tests", "data"), "*.tsv")
            If Path.GetFileName(tsv) = "plain_api.tsv" Then Continue For ' the pins of tests/plain_api.rs have no oracle columns
            For Each line As String In File.ReadAllLines(tsv).Skip(1)
                If line.Length = 0 Then Continue For
                Dim c As String() = line.Split(ControlChars.Tab)
                If c(2) <> "-" Then Continue For ' a row with an option is replayed by the C# tests
                Dim entry As CatalogEntry = Catalog.Plain(c(0))
                Dim inputs As Double() = c(3).Split(";"c).Select(Function(x) Double.Parse(x, CultureInfo.InvariantCulture)).ToArray()
                Expect(inputs.Length = entry.Numbers, c(0) & " " & c(1) & ": number of inputs")
                Dim got As IReadOnlyDictionary(Of String, Double) = entry.Call(inputs, New Integer() {})
                Dim value As Double
                If Not got.TryGetValue(c(4), value) Then value = got(String.Empty)
                Dim want As Double = Double.Parse(c(5), CultureInfo.InvariantCulture)
                Expect(Close(value, want), c(0) & " " & c(1) & " " & c(4) & ": " & value.ToString("R", CultureInfo.InvariantCulture) & ", expected " & c(5))
                rows += 1
            Next
        Next
        Expect(rows > 0, "no reference row")
    End Sub

    Private Sub PageFunctions()
        Dim root As String = FindRoot()
        Dim page As String = File.ReadAllText(Path.Combine(root, "vb", "README.md"))
        Dim names As New List(Of String)
        For Each m As Match In Regex.Matches(page, "^\| `([A-Z]\w*)\(", RegexOptions.Multiline)
            names.Add(m.Groups(1).Value)
        Next
        Expect(names.Count > 0, "no function on the page")
        Dim methods As MethodInfo() = GetType(Pressure).GetMethods(BindingFlags.Public Or BindingFlags.Static)
        For Each n As String In names
            Dim found As Boolean = methods.Any(Function(mi) mi.Name = n)
            Expect(found, "the page names a function that is not in the assembly: " & n)
        Next
        ' The example and its output on the page match the example project.
        Dim code As Match = Regex.Match(page, "```vb\n(.*?)```", RegexOptions.Singleline)
        Expect(code.Success, "the page has no example")
        Dim source As String = File.ReadAllText(Path.Combine(root, "vb", "example", "Program.vb"))
        Expect(code.Groups(1).Value.Trim() = source.Trim(), "the example of the page is not vb/example/Program.vb")
    End Sub
End Module
