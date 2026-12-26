--  Thick cylinders and spheres (Lame). Pressures in Pa (tension positive), radii in m.
--
--  Each function has a plain call, a _U call (Measured inputs, result with a standard
--  deviation) and a _Propagate call (values, standard deviations, optional correlation
--  matrix, and the gradient). The inputs are, in order: P_I, P_O, R_I, R_O, R.
--  Range: 0 < R_I < R_O and R_I <= R <= R_O.

package Ricemath_Pressure.Cylinder is

   --  The radial and hoop stress of a thick sphere in Pa.
   type Sphere_Result is record
      Status : Outcome;
      Radial : Real := 0.0;
      Hoop   : Real := 0.0;
   end record;

   --  s_r = (p_i r_i^2 - p_o r_o^2 - (p_i - p_o) r_i^2 r_o^2 / r^2) / (r_o^2 - r_i^2)
   function Lame_Radial_Stress (P_I, P_O, R_I, R_O, R : Real) return Real_Result;
   function Lame_Radial_Stress_U (P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result;
   function Lame_Radial_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  s_t = (p_i r_i^2 - p_o r_o^2 + (p_i - p_o) r_i^2 r_o^2 / r^2) / (r_o^2 - r_i^2)
   function Lame_Hoop_Stress (P_I, P_O, R_I, R_O, R : Real) return Real_Result;
   function Lame_Hoop_Stress_U (P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result;
   function Lame_Hoop_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The same with r^3 and r_o^3 - r_i^3; the hoop term has the factor 1/2.
   function Thick_Sphere_Stresses (P_I, P_O, R_I, R_O, R : Real) return Sphere_Result;
   --  _U gives the two outputs in Outputs (1) = radial and Outputs (2) = hoop.
   function Thick_Sphere_Stresses_U (P_I, P_O, R_I, R_O, R : Measured) return Propagated_Set;
   function Thick_Sphere_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

end Ricemath_Pressure.Cylinder;
