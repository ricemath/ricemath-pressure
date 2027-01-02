<!-- user-page -->
# ricemath_pressure for Ada

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

`ricemath_pressure` is an Ada 2022 library for vessels and pipes under pressure. It is written in Ada.
It has the same function names, units and errors as the Rust library, the Python package and the other
language packages of ricemath-pressure.

## What it does

- It gives the stress in the wall of a thick cylinder or a thick sphere that has an inner and an outer pressure (Lame).
- It gives the wall thickness and the pressure of cylinders, spheres, ellipsoidal heads, conical shells and flat covers, the area balance of an opening and the loads of flange bolts.
- Each function has three forms:
  - the plain call: numbers in, one number (or one record) out;
  - the `_U` call: each input has a standard deviation, and the result has a standard deviation;
  - the `_Propagate` call: values, standard deviations, an optional correlation matrix, and the gradient of the result.
- A function never raises an exception for a bad input. It gives a result record with a status.

Units are SI: Pa, m. A tension is positive.

## Install from the source folder

You need GNAT (Ada 2022) and `gprbuild`.

1. Build the library in the folder `ada/`:

   ```
   gprbuild -P ricemath_pressure.gpr
   ```

2. In the project file of your program, add this line (use the real path of the folder):

   ```
   with "/path/to/ada/ricemath_pressure.gpr";
   ```

3. In your Ada code, add `with Ricemath_Pressure.Cylinder;`.

## One complete example

The file `examples/readme_example.adb` is this program:

```ada
with Ada.Long_Float_Text_IO;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Ricemath_Pressure;          use Ricemath_Pressure;
with Ricemath_Pressure.Cylinder;

procedure Readme_Example is

   function Text (Item : Real) return String is
      Buffer : String (1 .. 24);
   begin
      Ada.Long_Float_Text_IO.Put (Buffer, Item, Aft => 1, Exp => 0);
      return Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both);
   end Text;

   --  Hoop stress at the bore of a thick cylinder, with plain numbers.
   Stress : constant Real_Result := Cylinder.Lame_Hoop_Stress (50.0e6, 0.0, 0.05, 0.1, 0.05);

   --  The same, with the inner pressure known to 1 MPa (one standard deviation).
   Pressure : constant Measured_Result := Make_Measured (50.0e6, 1.0e6);
   Spread   : constant Uncertain_Result :=
     Cylinder.Lame_Hoop_Stress_U
       (Pressure.Item, Exact (0.0), Exact (0.05), Exact (0.1), Exact (0.05));

   --  A bad input: the outer radius is smaller than the inner radius.
   Bad : constant Real_Result := Cylinder.Lame_Hoop_Stress (50.0e6, 0.0, 0.1, 0.05, 0.07);

begin
   Ada.Text_IO.Put_Line ("hoop stress (Pa): " & Text (Stress.Value));
   Ada.Text_IO.Put_Line ("standard deviation (Pa): " & Text (Spread.Item.Std_Dev));
   if Bad.Status.Status /= Ok then
      Ada.Text_IO.Put_Line ("error: " & Image (Bad.Status));
   end if;
end Readme_Example;
```

Its output is:

```
hoop stress (Pa): 83333333.3
standard deviation (Pa): 1666666.7
error: argument `r_o` is outside its range
```

## How to read an error

Each plain result has a `Status` field of the type `Outcome`. When `Status.Status` is `Ok`, the `Value` is the answer.
When it is not `Ok`, the value is 0 and you must not use it. Call `Image (Status)` to get a text for your user.

| `Status.Status` | Meaning |
|---|---|
| `Out_Of_Range` | An input is outside the range where the formula is defined. `Status.Argument` is the name of the input. |
| `Not_Finite` | The result is not a finite number for this input. `Status.Argument` is the name of the input. |
| `Bad_Setting` | A setting is not valid. |
| `Bad_Std_Dev` | A standard deviation is negative, infinite or not a number. `Status.Argument` is the name of the input. |
| `Bad_Correlation` | The correlation matrix is not accepted. `Status.Reason` tells why: not the right size, a diagonal other than 1, not symmetric, or not positive semidefinite. |
| `Unavailable` | One output cannot be given for these inputs. `Status.Reason` tells why. |

## How to give an uncertainty

- `Make_Measured (Value, Std_Dev)` makes a number with its standard deviation. A negative, infinite or not-a-number
  standard deviation gives the status `Bad_Std_Dev`.
- `Exact (Value)` makes an exact number. Its standard deviation is 0.
- A `_U` call takes one `Measured` for each input. The result has `Value`, `Std_Dev` and a warning.
  The warning is `Near_Limit` when the value plus or minus 2 standard deviations leaves the range of an input.
  `Warning_Input` is the name of that input.
- A `_Propagate` call takes `Values` and `Std_Devs` (arrays that start at index 1) and an optional correlation matrix.
  Without a matrix the inputs are independent. The result has `Output` and `Gradient (1 .. Count)`:
  the derivative of the result for each input, in the order of the inputs.
  A function with two outputs (the sphere) gives `Outputs (1 .. 2)` and `Gradient (Output, Input)`.

## Settings

The functions of `cylinder`, `external` and `thickness` use no constant of a paper, so they take no settings argument. The package
`Ricemath_Pressure.Settings` holds the settings for the other functions. `Settings` has the field `Constants` (the
physical constants of CODATA 2022, each with a standard deviation). `Defaults` gives the built-in values.

| Call | Does |
|---|---|
| `Get (Item, "constants.speed_of_light")` | reads a number; `"..._sd"` reads its standard deviation |
| `Set_Fraction (Item, Key, Num, Den, Result)` | sets an exact integer ratio with magnitude at most 2^53 and a positive denominator |
| `Fingerprint (Item)` | gives the 64-bit FNV-1a identifier of `Yaml (Item)` |
| `Validate (Item)` | checks each value and standard deviation |
| `Settings_Data.Info_Count`, `Info_Key`, `Info_Unit`, `Info_Citation`, `Info_Locator`, `Info_Exact`, `Info_Text` | read generated metadata with one-based indices |
| `Set (Item, Key, Value, Result)` | sets a number; a value outside its range gives `Out_Of_Range` |
| `Set_Named (Item, "constants", "codata2022", Result)` | selects a named set |
| `Apply_Yaml`, `From_Yaml`, `From_File` | read a `.yml` text or file (section `pressure`) |
| `Apply_Env_Text`, `Apply_Env_Var`, `Apply_Environment` | read `.env` text or the variables `RICEMATH_PRESSURE_*` |
| `Set_Default`, `Default` | the settings that the program uses by default |
| `Yaml (Item)`, `Describe (Item)` | write the settings as a text, and describe each setting |

An `Apply` call changes nothing when it gives an error. The result holds the kind, the line and the byte range of the
error. A value can be a decimal number, a number in scientific notation or a fraction such as `1/3`.

## Functions

All functions are in the package `Ricemath_Pressure.Cylinder`. Inputs are: `P_I` and `P_O` the inner and outer pressure
in Pa (any sign, a tension is positive), `R_I` and `R_O` the inner and outer radius in m, and `R` the radius in m where
you want the stress. The range is `0 < R_I < R_O` and `R_I <= R <= R_O`. The forms `_U` and `_Propagate` take the inputs
in the same order.

| Function | Gives |
|---|---|
| `Lame_Radial_Stress (P_I, P_O, R_I, R_O, R)` | radial stress in Pa at radius `R` of a thick cylinder |
| `Lame_Hoop_Stress (P_I, P_O, R_I, R_O, R)` | hoop stress in Pa at radius `R` of a thick cylinder |
| `Thick_Sphere_Stresses (P_I, P_O, R_I, R_O, R)` | radial and hoop stress in Pa at radius `R` of a thick sphere (`Sphere_Result`: `Radial`, `Hoop`) |

The types `End_Condition` (`Open`, `Closed`, `Plane_Strain`) and `Shape` (`Tube`, `Sphere`) are in the same package.
The functions below have the plain, `_U` and `_Propagate` forms. The `Ends` or `Wall` argument comes last in a plain
and a `_U` call, and after `Std_Devs` in a `_Propagate` call. Pressures and moduli are in Pa, lengths in m, `Nu` has no unit.

| Function | Inputs | Gives |
|---|---|---|
| `Thick_Cylinder_Axial_Stress` | `P_I, P_O, R_I, R_O, Nu, Ends` | axial stress in Pa, the same at every radius |
| `Lame_Radial_Displacement` | `P_I, P_O, R_I, R_O, R, E_Modulus, Nu, Ends` | radial displacement in m at radius `R` |
| `Thin_Wall_Required_Thickness` | `P, R, Sigma_Allow, Joint_Efficiency, Wall` | required wall thickness in m (`Joint_Efficiency` in `(0, 1]`) |
| `Compound_Cylinder_Interface_Pressure` | `Interference, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer` | contact pressure in Pa of a shrink fit with open ends |
| `Thin_Wall_Membrane_Stresses` | `P, R, T, Wall, Ends` | `Membrane_Result`: `Hoop`, `Axial`, `Radial` in Pa |
| `Thick_Cylinder_Bore_Check` | `P_I, P_O, R_I, R_O, Nu, Sy, Ends` | `Bore_Result`: radial, hoop, axial, von Mises and Tresca stress in Pa, and the safety factor `Sy` / von Mises |
| `Compound_Cylinder_Stresses` | `Interference, P_I, P_O, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer, R` | `Compound_Result`: `Radial`, `Hoop` in Pa at radius `R` |

The package `Ricemath_Pressure.External` has the collapse pressure of a tube under outside pressure. `E` is in Pa, `T`, `D`
and `Length` in m.

| Function | Inputs | Gives |
|---|---|---|
| `External_Collapse_Long` | `E, Nu, T, D` | collapse pressure in Pa of a long tube |
| `External_Collapse_Finite` | `E, Nu, T, D, Length` | collapse pressure in Pa of a tube of finite length |
| `External_Collapse` (plain only) | `E, Nu, T, D, Length` | `Collapse_Result`: `Pressure` in Pa and `Governing` (`Long_Tube` or `Finite_Length`) |
| `External_Strain_Factor` | `Nu, D, T, Length` | hoop strain at collapse for `E = 1` (no unit) |

The package `Ricemath_Pressure.Thickness` has the wall thickness and the pressure of shells. These are calculation aids: they do
not show that a vessel meets a code, and the corrosion allowance is not added. `P` is the pressure in Pa, `T` the wall thickness
in m, `R` the inner radius in m, `S` the allowable stress in Pa, `E` the joint efficiency in `(0, 1]` (no unit). Every function
has the plain, `_U` and `_Propagate` forms, with the inputs in the order of the table. The type `Cover_Edge` is `Clamped` or
`Free_Turning`; the cover functions take `Edge` last in a plain and a `_U` call, and after `Std_Devs` in a `_Propagate` call.

| Function | Inputs | Gives |
|---|---|---|
| `Cylinder_Thickness_Hoop` | `P, R, S, E` | wall thickness in m so that the hoop stress of Lame at the bore is `S E` (`P < S E`) |
| `Cylinder_Pressure_Hoop` | `T, R, S, E` | pressure in Pa for the wall `T`, hoop stress |
| `Cylinder_Thickness_Axial` | `P, R, S, E` | wall thickness in m of a closed-end cylinder, axial stress |
| `Cylinder_Pressure_Axial` | `T, R, S, E` | pressure in Pa for the wall `T`, axial stress |
| `Sphere_Thickness` | `P, R, S, E` | wall thickness in m of a sphere or hemispherical head (`P < 2 S E`) |
| `Sphere_Pressure` | `T, R, S, E` | pressure in Pa for the wall `T` of a sphere |
| `Ellipsoidal_Head_Stresses` | `P, A, B, T` | `Head_Stresses_Result`: `Crown`, `Equator_Meridian`, `Equator_Hoop` in Pa (`A`, `B` the semi-axes in m) |
| `Ellipsoidal_Head_Thickness` | `P, A, B, S, E` | wall thickness in m of an ellipsoidal head |
| `Ellipsoidal_Head_Pressure` | `T, A, B, S, E` | pressure in Pa of an ellipsoidal head |
| `Conical_Shell_Stresses` | `P, R, T, Alpha` | `Cone_Stresses_Result`: `Hoop`, `Meridian` in Pa (`Alpha` the half angle in rad, `0 <= Alpha < Pi/2`) |
| `Conical_Shell_Thickness` | `P, R, S, E, Alpha` | wall thickness in m of a conical shell |
| `Conical_Shell_Pressure` | `T, R, S, E, Alpha` | pressure in Pa of a conical shell |
| `Flat_Circular_Cover_Thickness` | `P, A, S, E, Nu, Edge` | thickness in m of a flat circular cover of radius `A` (`P > 0`, `Nu` in `[-1, 0.5]`) |
| `Flat_Circular_Cover_Pressure` | `T, A, S, E, Nu, Edge` | pressure in Pa of a flat circular cover |
| `Opening_Area_Balance` | `D, T_R, T, Width, T_N, T_RN, Height, Extra` | `Opening_Result`: `Removed`, `Shell`, `Nozzle`, `Extra`, `Spare`, `Difference` in m^2 (`Difference` 0 or more means balanced) |
| `Flange_Bolt_Loads` | `G, B, P, Gasket_Stress_Operation, Gasket_Stress_Seating, Bolt_Stress` | `Bolt_Result`: `Operating`, `Seating`, `Governing` in N and `Bolt_Area` in m^2 |

The package `Ricemath_Pressure.Limit` has the limits of thick cylinders. The type `Criterion` is `Tresca` or
`Von_Mises_Closed_Ends` (von Mises for a wall that does not get longer). `How` is the criterion: it comes last in a plain
and a `_U` call, and after `Std_Devs` in a `_Propagate` call. A function with several outputs gives them in `Outputs` of a
`Propagated_Set` in `_U` and `_Propagate`. `Largest_Unsupported_Length` has a plain call only.

| Function | Inputs | Gives |
|---|---|---|
| `Largest_Unsupported_Length` (plain only) | `P, E, Nu, T, D, Design_Factor` | `Length_Result`: `Kind` is `Any_Length` or `Length_Value`, and `Length` in m |
| `Autofrettage_Pressure` | `R_I, R_O, C, Sy, How` | pressure in Pa that takes the plastic zone of a thick cylinder to radius `C` |
| `Full_Yield_Pressure` | `R_I, R_O, Sy, How` | pressure in Pa at which the whole wall is plastic (not a burst pressure) |
| `Autofrettage_Residual_Stresses` | `R_I, R_O, C, Sy, How, R` | `Residual_Result`: `Radial` and `Hoop` in Pa at radius `R`, and `Bore_Reyields` |
| `Thick_Cylinder_Thermal_Stress` | `E, Alpha, Nu, R_I, R_O, Dt, R` | `Thermal_Result`: `Radial`, `Hoop`, `Axial` in Pa for the temperature difference `Dt` in K |

The package `Ricemath_Pressure.Piping` has the pipe and saddle functions. Pressures and stresses are in Pa, lengths and
thicknesses in m, moments in N m, forces in N. Each function has the plain, `_U` and `_Propagate` forms.
A square root at 0 has no derivative: `_U` and `_Propagate` then give `Unavailable` when an input has a standard deviation.

| Function | Inputs | Gives |
|---|---|---|
| `Pipe_Pressure_Thickness` | `P, D_O, S` | wall thickness in m for the pressure `P` (`0 <= P < S`) |
| `Pipe_Pressure_Thickness_Simple` | `P, D_O, S` | the simple form `P D_O / (2 S)` in m |
| `Pipe_Pressure_From_Thickness` | `T, D_O, S` | pressure in Pa that a wall of thickness `T` carries |
| `Pipe_Thickness_With_Allowances` | `T, C` | thickness `T + C` in m |
| `Pipe_Order_Thickness` | `T_M, Tol` | thickness to order in m: `T_M / (1 - Tol)` |
| `Pipe_Bending_Stress` | `M_In, M_Out, I_In, I_Out, Z` | resultant bending stress in Pa |
| `Pipe_Torsion_Stress` | `M_T, Z` | torsion stress `M_T / (2 Z)` in Pa |
| `Pipe_Displacement_Stress` | `S_A, S_B, S_T` | displacement stress range in Pa |
| `Pipe_Sustained_Stress` | `P, D, T, F_Axial, M_In, M_Out, M_T, I_In, I_Out, Area, Z` | sustained stress in Pa |
| `Pipe_Sustained_Check` | `S_L, S_H` | `Check_Result`: `Ratio` (no unit) and `Margin` in Pa |
| `Saddle_Bending_Moments` | `Q, L, R, H, A` | `Moments_Result`: `Midspan` and `Saddle` in N m |
| `Saddle_Longitudinal_Stress` | `M, R, T, K1` | longitudinal stress in Pa at a saddle |
| `Saddle_Shear_Stress` | `V, R, T` | shear stress in Pa at a saddle |

The array calls are in `Ricemath_Pressure.Batch`; see below.

All real numbers are `Long_Float` (the subtype `Real`).

## Release notes

- Unreleased: the functions of the modules `cylinder`, `external`, `thickness`, `limit` and `piping` (see Functions).
- 0.1.0: the types `Outcome`, `Measured`, `Uncertain` and the matrix types; the functions `Lame_Radial_Stress`,
  `Lame_Hoop_Stress` and `Thick_Sphere_Stresses`, each with the plain, `_U` and `_Propagate` forms.

## Licence

MIT OR Apache-2.0.

## Array calls

The array calls of the C header are in `Ricemath_Pressure.Batch`.

## Batch calls

`Ricemath_Pressure.Batch` has these procedures. Each takes one `Real_Array` per scalar input,
then `Output : in out Real_Array` and `Result : out Batch_Result`.

| Procedure | Input arrays, in order |
|---|---|
| `Cylinder_Thickness_Hoop_Batch` | `P, R, S, E` |
| `Cylinder_Pressure_Hoop_Batch` | `T, R, S, E` |
| `Pipe_Pressure_Thickness_Batch` | `P, D_O, S` |
| `Pipe_Pressure_Thickness_Simple_Batch` | `P, D_O, S` |
| `Pipe_Bending_Stress_Batch` | `M_In, M_Out, I_In, I_Out, Z` |
| `Pipe_Displacement_Stress_Batch` | `S_A, S_B, S_T` |
| `Saddle_Shear_Stress_Batch` | `V, R, T` |
| `Saddle_Longitudinal_Stress_Batch` | `M, R, T, K1` |

The caller supplies the output memory. All arrays must have equal lengths; their lower bounds
may differ. Empty arrays succeed. A length mismatch writes nothing and gives `Out_Of_Range`
with argument `length`. Each result has the same bits as its scalar call. A failed scalar call
returns its status and a zero-based `Bad_Index`, writes the successful prefix, and leaves the
failed element and the suffix unchanged. `Bad_Index` is meaningful only for a scalar failure.

## Technical notes

### Tests

The tests also need AUnit.

To run the tests, run `sh gate.sh` in the folder `ada/`. The last line of the output has no error when all tests pass.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
