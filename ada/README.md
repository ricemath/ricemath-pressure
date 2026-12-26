<!-- user-page -->
# ricemath_pressure (Ada)

Pressure vessel formulas for Ada 2022. You give numbers in SI units (Pa, m). You get a result record. The
library never raises an exception for a bad input. This version has the thickness and the pressure of
cylinders and spheres. More functions will come in later versions.

## Install

Use the source folder. Add the project file to your own project:

```
with "path/to/ada/ricemath_pressure.gpr";
```

Or run `alr with ricemath_pressure --use=path/to/ada` in your Alire crate. Build with `gprbuild`.

## Example

```ada
with Ada.Text_IO;
with Ricemath_Pressure;
with Ricemath_Pressure.Thickness;

procedure Example is
   use type Ricemath_Pressure.Status;
   package Vessel is new Ricemath_Pressure.Thickness (Long_Float);
   R : constant Vessel.Result :=
     Vessel.Cylinder_Thickness_Hoop (P => 2.0E6, R => 0.5, S => 138.0E6, E => 0.85);
begin
   if R.State = Ricemath_Pressure.Ok then
      Ada.Text_IO.Put_Line ("t =" & R.Value'Image & " m");
   else
      Ada.Text_IO.Put_Line ("error: " & Ricemath_Pressure.Reason (R.State) & ": " & R.Argument);
   end if;
end Example;
```

Output:

```
t = 8.59908266372576E-03 m
```

## How to read an error

Each function gives a `Result` with three parts: `State`, `Argument` and `Value`.
If `State` is `Ok`, use `Value`. If not, `Value` is 0 and `Argument` names the input that is wrong.

| State | Meaning |
|---|---|
| `Out_Of_Range` | the input named in `Argument` is outside the range of the formula |
| `Not_Finite` | the result is not a finite number |
| `Bad_Setting` | a setting is not valid |

## Uncertainty and settings

This version has no uncertain form and no settings. The functions listed below use no setting.

## Functions

Each package is generic over the real type. Make one instance, for example `Ricemath_Pressure.Thickness (Long_Float)`.
All functions have the inputs `(P or T, R, S, E)`: `P` pressure in Pa, `T` wall thickness in m, `R` inner radius in m (above 0),
`S` allowable stress in Pa (above 0), `E` joint efficiency (above 0, at most 1). The result is in the unit of the first input's partner (m or Pa).

| Function | What it does |
|---|---|
| `Cylinder_Thickness_Hoop`, `Cylinder_Pressure_Hoop` | thickness in m with the Lame hoop stress at the bore equal to `S E`; and the inverse |
| `Cylinder_Thickness_Axial`, `Cylinder_Pressure_Axial` | the same for the axial stress of a closed-end cylinder |
| `Sphere_Thickness`, `Sphere_Pressure` | the same for a sphere or hemispherical head |

For `Cylinder_Thickness_Hoop`, `P` must be below `S E`. For `Sphere_Thickness`, `P` must be below `2 S E`.

These are calculation aids. They do not show that a vessel meets a code.

## Release notes

- 0.1.0: thickness and pressure of cylinders and spheres.
