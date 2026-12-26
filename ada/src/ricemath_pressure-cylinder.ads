with Ricemath_Pressure.Uncertain;

--  Thick cylinders and spheres (Lame). Pressures in Pa, radii in m.
--  The inputs are p_i, p_o, r_i, r_o, r with 0 < r_i < r_o and r_i <= r <= r_o.
package Ricemath_Pressure.Cylinder is

   use Ricemath_Pressure.Uncertain;

   --  Radial stress in Pa at radius R of a thick cylinder.
   function Lame_Radial_Stress (P_I, P_O, R_I, R_O, R : Real) return Result;

   function Lame_Radial_Stress_U (P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result;

   function Lame_Radial_Stress_Propagate
     (Values : Vector; Std_Devs : Vector; Correlation : Matrix := No_Matrix) return Propagated;

   --  Hoop stress in Pa at radius R of a thick cylinder.
   function Lame_Hoop_Stress (P_I, P_O, R_I, R_O, R : Real) return Result;

   function Lame_Hoop_Stress_U (P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result;

   function Lame_Hoop_Stress_Propagate
     (Values : Vector; Std_Devs : Vector; Correlation : Matrix := No_Matrix) return Propagated;

   --  Radial and hoop stress in Pa at radius R of a thick sphere.
   type Sphere_Result is new Outcome with record
      Radial : Real := 0.0;
      Hoop   : Real := 0.0;
   end record;

   function Thick_Sphere_Stresses (P_I, P_O, R_I, R_O, R : Real) return Sphere_Result;

   type Sphere_Uncertain is new Outcome with record
      Radial : Uncertain_Result;
      Hoop   : Uncertain_Result;
   end record;

   function Thick_Sphere_Stresses_U (P_I, P_O, R_I, R_O, R : Measured) return Sphere_Uncertain;

   --  Radial output and hoop output with their gradients.
   type Sphere_Propagated (N : Natural) is new Outcome with record
      Radial : Propagated (N);
      Hoop   : Propagated (N);
   end record;

   function Thick_Sphere_Stresses_Propagate
     (Values : Vector; Std_Devs : Vector; Correlation : Matrix := No_Matrix)
      return Sphere_Propagated;

end Ricemath_Pressure.Cylinder;
