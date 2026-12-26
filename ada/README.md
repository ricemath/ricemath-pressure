<!-- user-page -->
# ricemath_pressure for Ada

This library calculates stresses in pressure vessels. It is a pure Ada 2022 port of the Rust crate `ricemath-pressure`. It needs only the Ada standard library.

This version has the thick-wall functions `Lame_Radial_Stress`, `Lame_Hoop_Stress` and `Thick_Sphere_Stresses`. Other functions are not yet in the Ada library.

## Install

Use the source folder of the repository. The folder `ada/` is an Alire crate with the name `ricemath_pressure`. To use it in your own crate, add a pin:

```
alr with ricemath_pressure --use=/path/to/ricemath-pressure/ada
```

You can also use the project file in a GNAT project:

```
with "/path/to/ricemath-pressure/ada/ricemath_pressure.gpr";
```

## Example

```ada
with Ada.Long_Float_Text_IO;
with Ada.Text_IO;
with Ricemath_Pressure;          use Ricemath_Pressure;
with Ricemath_Pressure.Cylinder;

procedure Hoop is
   R : constant Result := Cylinder.Lame_Hoop_Stress (50.0E6, 0.0, 0.05, 0.1, 0.05);
begin
   if R.Status /= Ok then
      Ada.Text_IO.Put_Line ("error: " & Texts.To_String (R.Reason));
      return;
   end if;
   Ada.Text_IO.Put ("hoop stress: ");
   Ada.Long_Float_Text_IO.Put (R.Value, Fore => 1, Aft => 1, Exp => 0);
   Ada.Text_IO.Put_Line (" Pa");
end Hoop;
```

Output:

```
hoop stress: 83333333.3 Pa
```

## Errors

A function never raises an exception for a bad input. It gives a record with these fields:

- `Status`: `Ok` when the call worked. Other values are `Out_Of_Range`, `Not_Finite`, `Bad_Setting`, `Bad_Std_Dev`, `Bad_Correlation` and `Unavailable`.
- `Argument`: the name of the argument that caused the error, for example `r`. Use `Texts.To_String (R.Argument)`.
- `Reason`: a short text that tells why the call failed.
- `Value`: the result. It is 0.0 when `Status` is not `Ok`.

Always test `Status` before you use `Value`.

## Uncertainty

Each function has a form that ends in `_U` and a form that ends in `_Propagate`. Use the package `Ricemath_Pressure.Uncertain`.

- Make a number with an uncertainty with `Make (value, std_dev)`. The standard deviation must be finite and not negative. Use `Exact (value)` for a number without uncertainty.
- The `_U` form takes one `Measured` for each input. It gives the value and its standard deviation in `Value` and `Std_Dev`.
- The `_Propagate` form takes the values, the standard deviations and an optional correlation matrix. It gives the value, its standard deviation and the gradient (the change of the result for a unit change of each input). A correlation matrix must be symmetric, must have 1.0 on the diagonal and must be positive semidefinite. If not, `Status` is `Bad_Correlation`.

## Settings

The functions in this version use no constant of a paper, so they take no settings. The settings functions (defaults, file, environment variables `RICEMATH_PRESSURE_*`, YAML text) are not yet in the Ada library.

## Functions

All values are in SI units: pressure in Pa, length in m. Each function needs `0 < r_i < r_o` and `r_i <= r <= r_o`.

- `Cylinder.Lame_Radial_Stress (P_I, P_O, R_I, R_O, R)`: radial stress in Pa at radius `R` of a thick cylinder. Inputs: inner pressure (Pa), outer pressure (Pa), inner radius (m), outer radius (m), radius (m).
- `Cylinder.Lame_Hoop_Stress (P_I, P_O, R_I, R_O, R)`: hoop stress in Pa. Same inputs.
- `Cylinder.Thick_Sphere_Stresses (P_I, P_O, R_I, R_O, R)`: radial and hoop stress in Pa of a thick sphere, in the fields `Radial` and `Hoop`. Same inputs.

## Release notes

- First version: the three functions above, with the `_U` and `_Propagate` forms.
