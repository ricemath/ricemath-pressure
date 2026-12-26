--  Thickness of cylinders and spheres (module thickness, first part).
--  Same names, ranges and errors as the Rust functions of src/thickness.rs.
generic
   type Real is digits <>;
package Ricemath_Pressure.Thickness is

   type Result is record
      State    : Status := Ok;
      Argument : Name := "   ";
      Value    : Real := 0.0;
   end record;

   function Cylinder_Thickness_Hoop (P, R, S, E : Real) return Result;
   function Cylinder_Pressure_Hoop (T, R, S, E : Real) return Result;
   function Cylinder_Thickness_Axial (P, R, S, E : Real) return Result;
   function Cylinder_Pressure_Axial (T, R, S, E : Real) return Result;
   function Sphere_Thickness (P, R, S, E : Real) return Result;
   function Sphere_Pressure (T, R, S, E : Real) return Result;

end Ricemath_Pressure.Thickness;
