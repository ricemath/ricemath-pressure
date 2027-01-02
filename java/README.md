<!-- user-page -->
# com.ricemath.pressure (Java)

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Formulas for pressure vessels, thick cylinders and process piping, for Java 22 or later. You give plain
numbers and get plain numbers. A number with a standard deviation gives a result with a standard
deviation. Units are SI (Pa, m, N); angles are in radians. This is a calculation aid, not a code check.
The package has no dependency. It calls the C library of this repository with the Foreign Function and
Memory API.

## Maven and Gradle

Use one dependency with Java 22 or later. The jar includes the native library; no C library install
is needed. Run Java with `--enable-native-access=ALL-UNNAMED`.

Maven:

```xml
<dependency>
  <groupId>com.ricemath</groupId>
  <artifactId>ricemath-pressure</artifactId>
  <version>0.1.0</version>
</dependency>
```

Gradle:

```groovy
implementation 'com.ricemath:ricemath-pressure:0.1.0'
```

Bundled platforms: Linux x86_64 and aarch64, macOS x86_64 and aarch64, Windows x86_64.
Windows aarch64 is not bundled. Each native library is extracted from
`native/<os>-<arch>/<file>` to a private temporary directory. The library is unloaded and its
temporary directory removed when the JVM shuts down. An unsupported platform error names the
platform and the `ricemath.pressure.lib` override property.

The Java property `ricemath.pressure.lib` takes priority over the environment variable
`RICEMATH_PRESSURE_LIB`. Either selects an explicit native library file instead of the bundled one.

## Install from the source folder

To use the source folder, build the C library, then compile the Java files of the folder `java/`:

```sh
cargo build --release -p ricemath-pressure-capi
javac --release 22 -d java/out $(find java/src java/generated -name '*.java')
```

Set `RICEMATH_PRESSURE_LIB` or `ricemath.pressure.lib` to the absolute path of the built library
when running directly from compiled classes. For example, on Linux:

```sh
export RICEMATH_PRESSURE_LIB="$PWD/target/release/libricemath_pressure_capi.so"
```

On macOS use `libricemath_pressure_capi.dylib`; on Windows use `ricemath_pressure_capi.dll`.

## Example

```java
import com.ricemath.pressure.Measured;
import com.ricemath.pressure.Pressure;
import com.ricemath.pressure.PressureException;
import com.ricemath.pressure.Uncertain;

public final class Example {
    public static void main(String[] args) {
        // A number gives a number: hoop stress at the bore of a thick cylinder, in Pa.
        double hoop = Pressure.lameHoopStress(50e6, 0, 0.05, 0.1, 0.05);
        System.out.printf("hoop stress: %.6e Pa%n", hoop);

        // A Measured argument gives an uncertain result.
        Uncertain u = Pressure.lameHoopStress(new Measured(50e6, 1e6), Measured.exact(0), Measured.exact(0.05),
            Measured.exact(0.1), Measured.exact(0.05));
        System.out.printf("with uncertainty: %.6e Pa, standard deviation %.6e Pa%n", u.value(), u.stdDev());

        // A wrong input gives a PressureException with kind, argument and reason.
        try {
            Pressure.lameHoopStress(50e6, 0, 0.05, 0.1, 0.5);
        } catch (PressureException e) {
            System.out.println("error kind: " + e.kind());
        }
    }
}
```

Compile it with `javac -cp java/out -d java/out java/examples/Example.java`. Run it with
`java --enable-native-access=ALL-UNNAMED -cp java/out Example`. The output is:

```text
hoop stress: 8.333333e+07 Pa
with uncertainty: 8.333333e+07 Pa, standard deviation 1.666667e+06 Pa
error kind: OutOfRange
```

## Errors

A wrong input throws `PressureException`. It has three fields:

- `kind()`: the kind, for example `OutOfRange`, `NotFinite`, `BadStdDev` or `BadCorrelation`.
- `argument()`: the name of the argument or of the setting.
- `reason()`: the reason in words.

For a config text, `line()` gives the line of the error.

## Uncertain numbers

Each function that has an uncertain form accepts `Measured` arguments in place of numbers. Use
`new Measured(value, stdDev)` or `Measured.exact(value)`. The result is an `Uncertain`
(`value()`, `stdDev()` and `warning()`), or a record with an `Uncertain` for each output. The standard
deviations are independent unless you give a correlation matrix as the last argument. The matrix is
square, with one row for each `Measured` argument. The warning is `null` or has a kind
(`near_limit` or `outside_calibration`) and the name of the input.

## Batch calls

Each method ending in `Batch` takes one `double[]` per input and a final `double[] out`.
All arrays must have the same length; empty arrays are accepted. The caller owns the output,
which may also be an input array. Each valid result has the same bits as the scalar call.
Invalid elements become `NaN`; valid elements are still written. After writing the results,
the call throws `PressureException` for the first invalid element, with its zero-based
`elementIndex()`. Other errors have `elementIndex() == -1`. Null arrays and unequal lengths
throw before any output is changed.

## Settings

A function that uses a constant of a paper takes an optional `Settings` argument. No function reads a
setting yet, so the result does not change. The class `Settings` has these calls:

| Call | Use |
|---|---|
| `new Settings()` | the default settings |
| `Settings.fromFile(path)` | the defaults, then a `.yml` file |
| `Settings.fromEnv()`, `Settings.fromEnv(map)` | the defaults, then the variables `RICEMATH_PRESSURE_*` |
| `applyFile`, `applyYaml`, `applyEnvText`, `applyEnv` | apply more text to the settings |
| `get(key)`, `set(key, value)`, `setFraction`, `setNamed` | read and write one setting |
| `Settings.setDefault(settings)`, `Settings.getDefault()` | the settings of a call without a settings argument |
| `yaml()` | the settings as config text |
| `describe()` | each key with value, unit, citation and the place of the value |

The C library parses the config text. A bad text throws `PressureException` and the settings stay as
they were. The format is in `docs/pages/settings.md`.

## Functions

Each function is a static method of `Pressure` with the name in camel case. Each result with
several outputs is a record with named fields.

<!-- functions:start -->
- `Membrane thinWallMembraneStresses(double p, double r, double t, Shape shape, Ends ends)`: Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m. Units: p Pa; r, t m; stresses Pa. Range: r > 0, t > 0; cylinder with plane strain is refused. Has an uncertain form.
- `double thinWallRequiredThickness(double p, double r, double sigmaAllow, double jointEfficiency, Shape shape)`: Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa. Units: p, s Pa; r, t m. Range: p >= 0, r > 0, s > 0, 0 < eff <= 1. Has an uncertain form.
- `double lameRadialStress(double pI, double pO, double rI, double rO, double r)`: Lame radial stress in Pa at radius `r` in m. Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o. Has an uncertain form.
- `double lameHoopStress(double pI, double pO, double rI, double rO, double r)`: Lame hoop stress in Pa at radius `r` in m. Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o. Has an uncertain form.
- `double thickCylinderAxialStress(double pI, double pO, double rI, double rO, double nu, Ends ends)`: Axial stress of a thick cylinder in Pa. Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o; nu in [-1, 1/2]. Has an uncertain form.
- `double lameRadialDisplacement(double pI, double pO, double rI, double rO, double r, double eModulus, double nu, Ends ends)`: Radial movement in m at radius `r`; `e_modulus` in Pa. Units: p, E Pa; radii m; u m. Range: 0 < r_i < r_o, r_i <= r <= r_o, E > 0, nu in [-1, 1/2]. Has an uncertain form.
- `BoreCheck thickCylinderBoreCheck(double pI, double pO, double rI, double rO, double nu, double sy, Ends ends)`: Stresses at the bore of a thick cylinder; `sy` in Pa. Units: p, Sy Pa; radii m; stresses Pa; n no unit. Range: 0 < r_i < r_o; nu in [-1, 1/2]; Sy > 0. Has an uncertain form.
- `ThickSphere thickSphereStresses(double pI, double pO, double rI, double rO, double r)`: Stresses of a thick sphere at radius `r` in m. Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o. Has an uncertain form.
- `double compoundCylinderInterfacePressure(double delta, double rI, double rC, double rO, double eInner, double nuInner, double eOuter, double nuOuter)`: Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m. Units: delta, radii m; E, p Pa. Range: delta >= 0, 0 < r_i < r_c < r_o, E > 0, nu in [-1, 1/2]. Has an uncertain form.
- `CompoundStresses compoundCylinderStresses(double delta, double pI, double pO, double rI, double rC, double rO, double eInner, double nuInner, double eOuter, double nuOuter, double r)`: Stresses of a compound cylinder at radius `r` in m. Units: delta, radii m; E, p, stresses Pa. Range: as the interface pressure; r_i <= r <= r_o. Has an uncertain form.
- `double cylinderThicknessHoop(double p, double r, double s, double e)`: Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`. Units: p, s Pa; r, t m. Range: 0 <= p < s e, r > 0, s > 0, 0 < e <= 1. Has an uncertain form.
- `double cylinderPressureHoop(double t, double r, double s, double e)`: Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit. Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1. Has an uncertain form.
- `double cylinderThicknessAxial(double p, double r, double s, double e)`: Wall thickness in m of a closed-end cylinder for the axial stress limit. Units: p, s Pa; r, t m. Range: p >= 0, r > 0, s > 0, 0 < e <= 1. Has an uncertain form.
- `double cylinderPressureAxial(double t, double r, double s, double e)`: Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit. Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1. Has an uncertain form.
- `double sphereThickness(double p, double r, double s, double e)`: Wall thickness in m of a sphere. Units: p, s Pa; r, t m. Range: 0 <= p < 2 s e, r > 0, s > 0, 0 < e <= 1. Has an uncertain form.
- `double spherePressure(double t, double r, double s, double e)`: Pressure in Pa of a sphere wall `t` in m. Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1. Has an uncertain form.
- `HeadStresses ellipsoidalHeadStresses(double p, double a, double b, double t)`: Membrane stresses of an ellipsoidal head; `a` and `b` in m. Units: p Pa; a, b, t m; result Pa. Range: p >= 0, a, b, t > 0. Has an uncertain form.
- `double ellipsoidalHeadThickness(double p, double a, double b, double s, double e)`: Thickness in m of an ellipsoidal head. Units: p, s Pa; a, b, t m. Range: p >= 0, a, b > 0, s > 0, 0 < e <= 1. Has an uncertain form.
- `double ellipsoidalHeadPressure(double t, double a, double b, double s, double e)`: Pressure in Pa of an ellipsoidal head of wall `t` in m. Units: t, a, b m; s, P Pa. Range: t >= 0, a, b > 0, s > 0, 0 < e <= 1. Has an uncertain form.
- `ConeStresses conicalShellStresses(double p, double r, double t, double alpha)`: Stresses of a cone; `alpha` in rad. Units: p Pa; r, t m; alpha rad. Range: p >= 0, r, t > 0, 0 <= alpha < pi/2. Has an uncertain form.
- `double conicalShellThickness(double p, double r, double s, double e, double alpha)`: Thickness in m of a cone; `alpha` in rad. Units: p, s Pa; r, t m; alpha rad. Range: p >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2. Has an uncertain form.
- `double conicalShellPressure(double t, double r, double s, double e, double alpha)`: Pressure in Pa of a cone of wall `t` in m; `alpha` in rad. Units: t, r m; s, P Pa; alpha rad. Range: t >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2. Has an uncertain form.
- `double flatCircularCoverThickness(double p, double a, double s, double e, double nu, CoverEdge edge)`: Thickness in m of a flat circular cover. Units: p, s Pa; a, t m. Range: p > 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5. Has an uncertain form.
- `double flatCircularCoverPressure(double t, double a, double s, double e, double nu, CoverEdge edge)`: Pressure in Pa of a flat circular cover of wall `t` in m. Units: t, a m; s, P Pa. Range: t >= 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5. Has an uncertain form.
- `OpeningBalance openingAreaBalance(double d, double tR, double t, double width, double tN, double tRn, double height, double extra)`: Area balance of an opening in m^2. Units: lengths m; areas m^2. Range: d, t > 0, width > d, other arguments >= 0. Has an uncertain form.
- `BoltLoads flangeBoltLoads(double g, double b, double p, double gasketStressOperation, double gasketStressSeating, double boltStress)`: Flange bolt loads in N and the bolt area in m^2. Units: g, b m; stresses, p Pa; loads N; area m^2. Range: g, b, bolt_stress > 0, others >= 0. Has an uncertain form.
- `double externalCollapseLong(double e, double nu, double t, double d)`: Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m. Units: E Pa; t, D m (D to the neutral axis); result Pa. Range: e>0, -1<=nu<=0.5, 0<t<d. Has an uncertain form.
- `double externalCollapseFinite(double e, double nu, double t, double d, double length)`: Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m. Units: E Pa; t, D, L m; result Pa. Range: as the long-tube formula, L/D > 0.45 sqrt(t/D). Has an uncertain form.
- `CollapseResult externalCollapse(double e, double nu, double t, double d, double length)`: The larger of the two collapse pressures in Pa, and the formula that governs. Units: E Pa; lengths m; result Pa and CollapseMode. Range: as the finite-length formula; a short tube gives the long-tube value.
- `double externalStrainFactor(double nu, double d, double t, double length)`: Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m. Units: lengths m; result has no unit. Range: 0<t<d, length>0. Has an uncertain form.
- `LengthLimit largestUnsupportedLength(double p, double e, double nu, double t, double d, double designFactor)`: Longest unsupported length in m for the external pressure `p` in Pa and a design factor. Units: p, E Pa; lengths m; result m or AnyLength. Range: p>0, design_factor>0.
- `double autofrettagePressure(double rI, double rO, double c, double sy, Criterion criterion)`: Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa. Units: radii m; Sy, p Pa. Range: 0<r_i<r_o, r_i<=c<=r_o, sy>0. Has an uncertain form.
- `AutofrettageResidual autofrettageResidualStresses(double rI, double rO, double c, double sy, Criterion criterion, double r)`: Residual stresses in Pa at radius `r` in m after autofrettage. Units: radii m; stresses Pa. Range: as autofrettage_pressure, r_i<=r<=r_o. Has an uncertain form.
- `double fullYieldPressure(double rI, double rO, double sy, Criterion criterion)`: Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa. Units: radii m; Sy, p Pa. Range: 0<r_i<r_o, sy>0. Has an uncertain form.
- `ThermalStresses thickCylinderThermalStress(double e, double alpha, double nu, double rI, double rO, double dt, double r)`: Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m. Units: E Pa; alpha 1/K; dT K; radii m; stresses Pa. Range: 0<r_i<r_o, r_i<=r<=r_o, e>0, alpha>0, -1<=nu<=0.5. Has an uncertain form.
- `double pipePressureThickness(double p, double dO, double s)`: Pipe wall in m for `p` and `s` in Pa and `d_o` in m. Units: p, s Pa; d_o, t m. Range: 0 <= p < s, d_o > 0, s > 0. Has an uncertain form.
- `double pipePressureThicknessSimple(double p, double dO, double s)`: Pipe wall in m, `p d_o / (2 s)`. Units: p, s Pa; d_o, t m. Range: p >= 0, d_o > 0, s > 0. Has an uncertain form.
- `double pipePressureFromThickness(double t, double dO, double s)`: Pressure in Pa of a pipe wall `t` in m. Units: p, s Pa; d_o, t m. Range: 0 <= t < d_o / 2, d_o > 0, s > 0. Has an uncertain form.
- `double pipeThicknessWithAllowances(double t, double c)`: Wall plus allowances in m. Units: m. Range: t >= 0, c >= 0. Has an uncertain form.
- `double pipeOrderThickness(double tM, double tol)`: Thickness in m to order for a mill tolerance `tol` (a fraction). Units: m; tol no unit. Range: t_m >= 0, 0 <= tol < 1. Has an uncertain form.
- `double pipeBendingStress(double mIn, double mOut, double iIn, double iOut, double z)`: Bending stress in Pa from moments in N m and section modulus `z` in m^3. Units: moments N m; z m^3; stress Pa. Range: moments finite, factors >= 0, z > 0. Has an uncertain form.
- `double pipeTorsionStress(double mT, double z)`: Torsion stress in Pa: `m_t` in N m, `z` in m^3. Units: N m; m^3; Pa. Range: m_t finite, z > 0. Has an uncertain form.
- `double pipeDisplacementStress(double sA, double sB, double sT)`: Displacement stress range in Pa. Units: Pa. Range: s_b >= 0, others finite. Has an uncertain form.
- `double pipeSustainedStress(double p, double d, double t, double fAxial, double mIn, double mOut, double mT, double iIn, double iOut, double area, double z)`: Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3. Units: p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3. Range: p >= 0, d > 2 t > 0, area > 0, z > 0, factors >= 0. Has an uncertain form.
- `SustainedCheck pipeSustainedCheck(double sL, double sH)`: Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa). Units: Pa; ratio no unit. Range: s_l >= 0, s_h > 0. Has an uncertain form.
- `SaddleMoments saddleBendingMoments(double q, double l, double r, double h, double a)`: Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m. Units: q N; lengths m; moments N m. Range: q >= 0, l > 0, r, h >= 0, 0 <= a <= l / 2. Has an uncertain form.
- `double saddleLongitudinalStress(double m, double r, double t, double k1)`: Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit. Units: N m; m; Pa. Range: m finite, r, t, k1 > 0. Has an uncertain form.
- `double saddleShearStress(double v, double r, double t)`: Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m. Units: N; m; Pa. Range: v finite, r, t > 0. Has an uncertain form.
- `void pipePressureThicknessBatch(double[] p, double[] dO, double[] s, double[] out)`: Batch call; inputs and output have equal lengths. Units: p, s Pa; d_o, t m.
- `void pipePressureThicknessSimpleBatch(double[] p, double[] dO, double[] s, double[] out)`: Batch call; inputs and output have equal lengths. Units: p, s Pa; d_o, t m.
- `void pipeBendingStressBatch(double[] mIn, double[] mOut, double[] iIn, double[] iOut, double[] z, double[] out)`: Batch call; inputs and output have equal lengths. Units: moments N m; z m^3; stress Pa.
- `void pipeDisplacementStressBatch(double[] sA, double[] sB, double[] sT, double[] out)`: Batch call; inputs and output have equal lengths. Units: Pa.
- `void saddleShearStressBatch(double[] v, double[] r, double[] t, double[] out)`: Batch call; inputs and output have equal lengths. Units: N; m; Pa.
- `void saddleLongitudinalStressBatch(double[] m, double[] r, double[] t, double[] k1, double[] out)`: Batch call; inputs and output have equal lengths. Units: N m; m; Pa.
- `void cylinderThicknessHoopBatch(double[] p, double[] r, double[] s, double[] e, double[] out)`: Batch call; inputs and output have equal lengths. Units: p, s Pa; r, t m.
- `void cylinderPressureHoopBatch(double[] t, double[] r, double[] s, double[] e, double[] out)`: Batch call; inputs and output have equal lengths. Units: t, r m; s, P Pa.
<!-- functions:end -->

## Release notes

- 0.1.0: first version. All functions of the C header, the uncertain forms, the class `Settings` and
  the errors, including batch calls on arrays.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
