# Numbers with an uncertainty

## Start with a plain call

Size a vessel wall from a pressure reading and an inner radius, in SI units:

```rust
use ricemath_pressure::thickness::cylinder_thickness_hoop;
fn main() {
    let wall = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85).unwrap();
    println!("wall = {:.6} mm", wall * 1e3);
}
```
```text
# output
wall = 8.599083 mm
```

Use uncertainty when the pressure reading or radius measurement has a known spread.
`std_dev` means one standard deviation: a measure of that spread, in the same unit
as the value. It is not a percentage or a maximum error. For example, a pressure
standard deviation of 100000 Pa is supplied as `1e5`, not as `5` for five percent.
A `std_dev` 0 means an exact number for this calculation.

## Without uncertainty nothing changes

Keep the plain call above when you need only the nominal wall thickness. Its
arguments and return type stay the same. Adding uncertainty gives the same nominal
value, with the same bits, plus its standard deviation and an optional warning.
Rust's `_u` call takes one `Measured(value, std_dev)` for each numeric input;
`Measured::exact(value)` supplies zero standard deviation. The lower-level
`_propagate` call takes a separate array of standard deviations beside the values.

The daily example is the same vessel wall: pressure 2 MPa with standard deviation
0.1 MPa and radius 0.5 m with standard deviation 0.001 m. Treat the supplied stress
limit and joint factor as exact choices here, not as measured material properties.
Compare the plain call above with this call:

```rust
use ricemath_pressure::{Measured, UncertainError};
use ricemath_pressure::thickness::cylinder_thickness_hoop_u;
fn main() -> Result<(), UncertainError> {
    let pressure = Measured::new(2e6, 1e5)?;
    let radius = Measured::new(0.5, 1e-3)?;
    let wall = cylinder_thickness_hoop_u(pressure, radius,
        Measured::exact(138e6), Measured::exact(0.85))?;
    println!("wall = {:.6} +/- {:.6} mm", wall.value * 1e3, wall.std_dev * 1e3);
    Ok(())
}
```
```text
# output
wall = 8.599083 +/- 0.434055 mm
```

Python (install [pyrmathpressure](../../python/README.md)) accepts `Measured`
under the same function name; a plain number is exact:

```python
import pyrmathpressure as rm
plain = rm.cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85)
wall = rm.cylinder_thickness_hoop(rm.Measured(2e6, 1e5),
    rm.Measured(0.5, 1e-3), 138e6, 0.85)
print(f"wall = {plain * 1e3:.6f} mm")
print(f"wall = {wall.value * 1e3:.6f} +/- {wall.std_dev * 1e3:.6f} mm")
```
```text
# output
wall = 8.599083 mm
wall = 8.599083 +/- 0.434055 mm
```

## Inputs

All inputs must be finite. Ranges describe the formula, not a material rating.

| Input | Unit | Range | Outside range |
|---|---|---|---|
| `p` | Pa | `0 <= p < s * e` | Plain range error |
| `r` | m | `r > 0` | Plain range error |
| `s` | Pa | `s > 0` | Plain range error |
| `e` | 1 | `0 < e <= 1` | Plain range error |
| Each standard deviation | Same as its value | Finite, nonnegative | `BadStdDev` |

## Errors

`BadStdDev` requires a finite, nonnegative standard deviation.
`Plain` wraps the ordinary Rust range or finite-result error; correct the named input.
`Unavailable` means a required derivative cannot give a finite uncertainty.
Python exposes these through `CallError.kind`. Inspect the reason before using the result.
Rust returns an error. Python raises `CallError` with `kind` and `key`.

## Warnings and unavailable results

A warning leaves the result available. In Rust, inspect `wall.warning`:
`Some(Warning { kind: WarningKind::NearLimit, input: "p" })` names an input whose
nominal value plus or minus two standard deviations leaves its range.
Its display text is `near_limit: p`. `OutsideCalibration` displays as
`outside_calibration: <input>` for functions with a calibration range.
A nominal input outside the formula range still returns an error.

An unavailable uncertainty is an error, not a zero standard deviation.
Rust uses `UncertainError::Unavailable(Unavailable { reason: ... })`, displayed as
`unavailable: <reason>`. With several outputs, a `Field` can be
`Err(Unavailable { reason: ... })` while other fields remain usable. A derivative
that is not finite, or a formula seam with too large a jump, can cause this.
For example, a stress magnitude at zero can have no single derivative.
The scalar wall example returns the whole error when its uncertainty is unavailable.

## Inputs that depend on each other

The `_u` form assumes independent inputs. Measurements from the same instrument or
quantities derived from one measurement can depend on each other. Use `_propagate`
with the values, standard deviations and a correlation matrix in input order
(`p, r, s, e` here). `None` means independent inputs. The matrix must be symmetric,
positive semidefinite and have ones on its diagonal; invalid matrices give
`BadCorrelation`. Settings are treated as independent of the inputs and each other.

Propagation is first order: the gradient at the nominal point determines the
output variance. This is a local approximation, not a full distribution or a
guaranteed interval. Large spreads and proximity to a formula boundary need care;
a warning does not make the linear approximation more accurate.

## Exact and measured settings

The current formulas use no settings. Their stress limits, elastic properties and
joint factors are caller inputs. Mark them exact only when that is appropriate
for the calculation; give a standard deviation when they represent measurements.

In the shipped `codata2022` settings, the gravitational constant is measured.
The speed of light, Planck constant, Boltzmann constant and elementary charge are
exact; the Stefan–Boltzmann constant is derived from exact constants and also has
zero standard deviation. See [settings](../pages/settings.md) and the
[record of constants](../../spec/constants.tsv). Changing a setting without a
`_sd` entry makes the replacement exact. None of these constants contributes to
the wall example.

## Pitfalls

Use standard deviations, not percentage values. Exact inputs have zero standard deviation.
Read `wall.warning`: `NearLimit` means a two-standard-deviation interval leaves the range.
A nominal value outside the range is still an error.
The `_u` form assumes independent inputs; use `_propagate` for input correlation.
Use `f64` in Rust. The library has no `f32` form.
These calculations do not establish compliance with a vessel or piping code.

## Related

[Uncertainty rules and correlated calls](../../spec/uncertainty.md).
[Plain wall sizing and range](size-a-cylinder-wall.md).
[Choose another task](index.md). [Settings](../pages/settings.md).

## The same wall in the language packages

Each program below prints three numbers in mm: the plain wall, the uncertain
wall's nominal value, and its standard deviation. Build or install the package
as described in its README first. The calls are adjacent so that you can compare
them. Each package has the uncertain call shown here now.

R supplies standard deviations by argument name. Perl, MATLAB and Octave supply
an array in argument order. The other programs supply a measured number for each
input with uncertainty. A zero standard deviation marks every exact input.

### C

```c
#include <stdio.h>
#include "ricemath_pressure.h"
int main(void) {
    double plain;
    rm_pressure_uncertain wall;
    rm_pressure_detail detail;
    if (rm_pressure_cylinder_thickness_hoop(2e6, .5, 138e6, .85, &plain, &detail)) return 1;
    if (rm_pressure_cylinder_thickness_hoop_u(
        (rm_pressure_measured){2e6, 1e5}, (rm_pressure_measured){.5, .001},
        (rm_pressure_measured){138e6, 0}, (rm_pressure_measured){.85, 0}, &wall, &detail)) return 1;
    printf("%.6f %.6f %.6f\n", plain*1e3, wall.value*1e3, wall.std_dev*1e3);
}
```
```text
# output
8.599083 8.599083 0.434055
```

### Go

```go
package main
import (
    "fmt"
    pressure "github.com/ricemath/ricemath-pressure/go"
)
func main() {
    plain, err := pressure.CylinderThicknessHoop(2e6, .5, 138e6, .85)
    if err != nil { panic(err) }
    p, err := pressure.NewMeasured(2e6, 1e5)
    if err != nil { panic(err) }
    r, err := pressure.NewMeasured(.5, .001)
    if err != nil { panic(err) }
    wall, err := pressure.CylinderThicknessHoopU(p, r, pressure.Exact(138e6), pressure.Exact(.85))
    if err != nil { panic(err) }
    fmt.Printf("%.6f %.6f %.6f\n", plain*1e3, wall.Value*1e3, wall.StdDev*1e3)
}
```
```text
# output
8.599083 8.599083 0.434055
```

### PHP

```php
<?php
require 'php/src/autoload.php';
use RiceMath\Pressure\Measured;
use RiceMath\Pressure\Pressure;
$plain = Pressure::cylinderThicknessHoop(2e6, .5, 138e6, .85);
$wall = Pressure::cylinderThicknessHoopUncertain(
    new Measured(2e6, 1e5), new Measured(.5, .001), Measured::exact(138e6), Measured::exact(.85));
printf("%.6f %.6f %.6f\n", $plain*1e3, $wall->value*1e3, $wall->stdDev*1e3);
```
```text
# output
8.599083 8.599083 0.434055
```

### Java

```java
import com.ricemath.pressure.*;
public class Guide {
    public static void main(String[] args) {
        double plain = Pressure.cylinderThicknessHoop(2e6, .5, 138e6, .85);
        Uncertain wall = Pressure.cylinderThicknessHoop(new Measured(2e6, 1e5),
            new Measured(.5, .001), Measured.exact(138e6), Measured.exact(.85));
        System.out.printf(java.util.Locale.ROOT, "%.6f %.6f %.6f%n",
            plain*1e3, wall.value()*1e3, wall.stdDev()*1e3);
    }
}
```
```text
# output
8.599083 8.599083 0.434055
```

### Kotlin

```kotlin
import com.ricemath.pressure.kotlin.*
import java.util.Locale
fun main() {
    val plain = cylinderThicknessHoop(2e6, .5, 138e6, .85)
    val wall = cylinderThicknessHoop(measured(2e6, 1e5), measured(.5, .001),
        measured(138e6), measured(.85))
    println("%.6f %.6f %.6f".format(Locale.ROOT, plain*1e3, wall.value*1e3, wall.stdDev*1e3))
}
```
```text
# output
8.599083 8.599083 0.434055
```

### C#

```csharp
using System;
using System.Globalization;
using Ricemath.Pressure;
class Guide {
    static void Main() {
        double plain = Pressure.CylinderThicknessHoop(2e6, .5, 138e6, .85);
        var wall = Pressure.CylinderThicknessHoopUncertain(
            new Measured(2e6, 1e5), new Measured(.5, .001), 138e6, .85);
        Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0:F6} {1:F6} {2:F6}",
            plain*1e3, wall.Value*1e3, wall.StdDev*1e3));
    }
}
```
```text
# output
8.599083 8.599083 0.434055
```

### Visual Basic

```vb
Imports System
Imports System.Globalization
Imports Ricemath.Pressure
Module Guide
    Sub Main()
        Dim plain = Pressure.CylinderThicknessHoop(2.0E6, 0.5, 138.0E6, 0.85)
        Dim wall = Pressure.CylinderThicknessHoopUncertain(
            New Measured(2.0E6, 1.0E5), New Measured(0.5, 0.001), 138.0E6, 0.85)
        Console.WriteLine(String.Format(CultureInfo.InvariantCulture, "{0:F6} {1:F6} {2:F6}",
            plain*1.0E3, wall.Value*1.0E3, wall.StdDev*1.0E3))
    End Sub
End Module
```
```text
# output
8.599083 8.599083 0.434055
```

### Swift

```swift
import Foundation
import RiceMathPressure
let plain = try cylinderThicknessHoop(p: Double(2e6), r: 0.5, s: 138e6, e: 0.85)
let wall = try cylinderThicknessHoop(p: Measured(2e6, stdDev: 1e5),
    r: Measured(0.5, stdDev: 0.001), s: .exact(138e6), e: .exact(0.85))
print(String(format: "%.6f %.6f %.6f", locale: Locale(identifier: "en_US_POSIX"),
    plain*1e3, wall.value*1e3, wall.stdDev*1e3))
```
```text
# output
8.599083 8.599083 0.434055
```

### JavaScript (WebAssembly)

```js
import { load, cylinderThicknessHoop } from "@ricemath/pressure";
await load();
const plain = cylinderThicknessHoop({p: 2e6, r: .5, s: 138e6, e: .85});
const wall = cylinderThicknessHoop({p: {value: 2e6, stdDev: 1e5},
    r: {value: .5, stdDev: .001}, s: 138e6, e: .85});
console.log([plain, wall.value, wall.stdDev].map(x => (x*1e3).toFixed(6)).join(" "));
```
```text
# output
8.599083 8.599083 0.434055
```

### R

```r
library(ricemathpressure)
plain <- cylinder_thickness_hoop(2e6, .5, 138e6, .85)
wall <- cylinder_thickness_hoop(2e6, .5, 138e6, .85, std_dev = c(p=1e5, r=.001))
cat(sprintf("%.6f %.6f %.6f\n", plain*1e3, wall$value*1e3, wall$std_dev*1e3))
```
```text
# output
8.599083 8.599083 0.434055
```

### MATLAB and Octave

```matlab
plain = ricemath.pressure.cylinder_thickness_hoop(2e6, .5, 138e6, .85);
[~, wall] = ricemath.pressure.cylinder_thickness_hoop(2e6, .5, 138e6, .85, ...
    'StdDev', [1e5 .001 0 0]);
fprintf('%.6f %.6f %.6f\n', plain*1e3, wall.value*1e3, wall.std_dev*1e3);
```
```text
# output
8.599083 8.599083 0.434055
```

### Fortran

```fortran
program guide
  use, intrinsic :: iso_c_binding, only: c_double
  use ricemath_pressure
  implicit none
  real(c_double) :: plain
  type(uncertain) :: wall
  call cylinder_thickness_hoop(2e6_c_double, .5_c_double, 138e6_c_double, .85_c_double, plain)
  call cylinder_thickness_hoop(measured(2e6_c_double, 1e5_c_double), &
       measured(.5_c_double, .001_c_double), measured(138e6_c_double, 0.0_c_double), &
       measured(.85_c_double, 0.0_c_double), wall)
  print '(f0.6,1x,f0.6,1x,f0.6)', plain*1e3, wall%value*1e3, wall%std_dev*1e3
end program guide
```
```text
# output
8.599083 8.599083 .434055
```

### Perl

```perl
use strict;
use warnings;
use Math::RiceMath::Pressure qw(cylinder_thickness_hoop);
my $plain = cylinder_thickness_hoop(2e6, .5, 138e6, .85);
my $wall = cylinder_thickness_hoop(2e6, .5, 138e6, .85,
    {std_dev => [1e5, .001, 0, 0]});
printf "%.6f %.6f %.6f\n", $plain*1e3, $wall->{value}*1e3, $wall->{std_dev}*1e3;
```
```text
# output
8.599083 8.599083 0.434055
```

### Ada

```ada
with Ada.Text_IO;
with Ricemath_Pressure; use Ricemath_Pressure;
with Ricemath_Pressure.Thickness; use Ricemath_Pressure.Thickness;
procedure Guide is
   package IO is new Ada.Text_IO.Float_IO (Real);
   Plain : constant Real_Result := Cylinder_Thickness_Hoop (2.0e6, 0.5, 138.0e6, 0.85);
   Wall : constant Uncertain_Result := Cylinder_Thickness_Hoop_U
     (Make_Measured (2.0e6, 1.0e5).Item, Make_Measured (0.5, 0.001).Item,
      Exact (138.0e6), Exact (0.85));
begin
   if Plain.Status.Status /= Ok or Wall.Status.Status /= Ok then
      raise Program_Error;
   end if;
   IO.Put (Plain.Value * 1.0e3, Fore => 1, Aft => 6, Exp => 0);
   Ada.Text_IO.Put (" ");
   IO.Put (Wall.Item.Value * 1.0e3, Fore => 1, Aft => 6, Exp => 0);
   Ada.Text_IO.Put (" ");
   IO.Put (Wall.Item.Std_Dev * 1.0e3, Fore => 1, Aft => 6, Exp => 0);
   Ada.Text_IO.New_Line;
end Guide;
```
```text
# output
8.599083 8.599083 0.434055
```

### COBOL

```cobol
       identification division.
       program-id. guide.
       data division.
       working-storage section.
       copy "structs.cpy".
       01 p comp-2 value 2000000.
       01 r comp-2 value 0.5.
       01 s comp-2 value 138000000.
       01 e comp-2 value 0.85.
       01 plain comp-2.
       01 mp.
          02 pv comp-2 value 2000000.
          02 ps comp-2 value 100000.
       01 mr.
          02 rv comp-2 value 0.5.
          02 rs comp-2 value 0.001.
       01 ms.
          02 sv comp-2 value 138000000.
          02 ss comp-2 value 0.
       01 me.
          02 ev comp-2 value 0.85.
          02 es comp-2 value 0.
       01 rc binary-long.
       01 a pic 9.999999.
       01 b pic 9.999999.
       01 c pic 9.999999.
       procedure division.
           call "rm_pressure_cylinder_thickness_hoop" using
               by value p r s e by reference plain pressure-detail
               returning rc
           if rc not = 0 move 1 to return-code goback end-if
           call "rmc_cylinder_thickness_hoop_u" using
               by reference mp mr ms me pressure-uncertain
               pressure-detail returning rc
           if rc not = 0 move 1 to return-code goback end-if
           compute a rounded = plain * 1000
           compute b rounded = pressure-uncertain-value * 1000
           compute c rounded = pressure-uncertain-std-dev * 1000
           display a " " b " " c
           stop run.
```
```text
# output
8.599083 8.599083 0.434055
```

### Excel (Office.js)

The plain formula returns one cell in m. The uncertain formula returns a row
with value in m, standard deviation in m, and an empty warning cell here.
The standard deviations follow all four values in input order. The output below
shows the numeric cells with nine decimal places.

```excel
=RICEMATH.PRESSURE.CYLINDER_THICKNESS_HOOP(2000000, 0.5, 138000000, 0.85)
=RICEMATH.PRESSURE.CYLINDER_THICKNESS_HOOP_U(2000000, 0.5, 138000000, 0.85, 100000, 0.001, 0, 0)
```
```text
# output
0.008599083
0.008599083 0.000434055
```

### Excel XLL

The numeric cells have the same meaning and display as above. The XLL uncertain
form takes each value immediately followed by its standard deviation.

```excel-xll
=PRESSURE_CYLINDER_THICKNESS_HOOP(2000000, 0.5, 138000000, 0.85)
=PRESSURE_CYLINDER_THICKNESS_HOOP_U(2000000, 100000, 0.5, 0.001, 138000000, 0, 0.85, 0)
```
```text
# output
0.008599083
0.008599083 0.000434055
```
