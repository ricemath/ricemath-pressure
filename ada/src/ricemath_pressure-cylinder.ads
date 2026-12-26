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

   type End_Condition is (Open, Closed, Plane_Strain);
   type Shape is (Cylinder, Sphere);

   type Membrane_Result is record
      Status : Outcome;
      Hoop   : Real := 0.0;
      Axial  : Real := 0.0;
      Radial : Real := 0.0;
   end record;

   type Bore_Result is record
      Status        : Outcome;
      Radial        : Real := 0.0;
      Hoop          : Real := 0.0;
      Axial         : Real := 0.0;
      Von_Mises     : Real := 0.0;
      Tresca        : Real := 0.0;
      Safety_Factor : Real := 0.0;
   end record;

   type Compound_Result is record
      Status : Outcome;
      Radial : Real := 0.0;
      Hoop   : Real := 0.0;
   end record;

   --  Axial stress s_z in Pa. Inputs of _Propagate: P_I, P_O, R_I, R_O, Nu.
   function Thick_Cylinder_Axial_Stress
     (P_I, P_O, R_I, R_O, Nu : Real; Ends : End_Condition) return Real_Result;
   function Thick_Cylinder_Axial_Stress_U
     (P_I, P_O, R_I, R_O, Nu : Measured; Ends : End_Condition) return Uncertain_Result;
   function Thick_Cylinder_Axial_Stress_Propagate
     (Values, Std_Devs : Real_Array; Ends : End_Condition;
      Correlation : Matrix := No_Correlation) return Propagated_Result;

   --  Radial displacement u in m. Inputs: P_I, P_O, R_I, R_O, R, E_Modulus, Nu.
   function Lame_Radial_Displacement
     (P_I, P_O, R_I, R_O, R, E_Modulus, Nu : Real; Ends : End_Condition) return Real_Result;
   function Lame_Radial_Displacement_U
     (P_I, P_O, R_I, R_O, R, E_Modulus, Nu : Measured; Ends : End_Condition)
      return Uncertain_Result;
   function Lame_Radial_Displacement_Propagate
     (Values, Std_Devs : Real_Array; Ends : End_Condition;
      Correlation : Matrix := No_Correlation) return Propagated_Result;

   --  Required thickness in m of a thin wall. Inputs: P, R, Sigma_Allow, Joint_Efficiency.
   function Thin_Wall_Required_Thickness
     (P, R, Sigma_Allow, Joint_Efficiency : Real; Wall : Shape) return Real_Result;
   function Thin_Wall_Required_Thickness_U
     (P, R, Sigma_Allow, Joint_Efficiency : Measured; Wall : Shape) return Uncertain_Result;
   function Thin_Wall_Required_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Wall : Shape;
      Correlation : Matrix := No_Correlation) return Propagated_Result;

   --  Contact pressure in Pa of a shrink fit. Inputs: Interference, R_I, R_C, R_O, E_Inner,
   --  Nu_Inner, E_Outer, Nu_Outer.
   function Compound_Cylinder_Interface_Pressure
     (Interference, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer : Real) return Real_Result;
   function Compound_Cylinder_Interface_Pressure_U
     (Interference, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer : Measured)
      return Uncertain_Result;
   function Compound_Cylinder_Interface_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Membrane stresses of a thin wall in Pa. Inputs: P, R, T. Outputs of _U and
   --  _Propagate: 1 = hoop, 2 = axial, 3 = radial.
   function Thin_Wall_Membrane_Stresses
     (P, R, T : Real; Wall : Shape; Ends : End_Condition) return Membrane_Result;
   function Thin_Wall_Membrane_Stresses_U
     (P, R, T : Measured; Wall : Shape; Ends : End_Condition) return Propagated_Set;
   function Thin_Wall_Membrane_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Wall : Shape; Ends : End_Condition;
      Correlation : Matrix := No_Correlation) return Propagated_Set;

   --  State of stress at the bore. Inputs: P_I, P_O, R_I, R_O, Nu, Sy. Outputs: 1 radial,
   --  2 hoop, 3 axial, 4 von Mises, 5 Tresca, 6 safety factor (infinite for von Mises 0).
   function Thick_Cylinder_Bore_Check
     (P_I, P_O, R_I, R_O, Nu, Sy : Real; Ends : End_Condition) return Bore_Result;
   function Thick_Cylinder_Bore_Check_U
     (P_I, P_O, R_I, R_O, Nu, Sy : Measured; Ends : End_Condition) return Propagated_Set;
   function Thick_Cylinder_Bore_Check_Propagate
     (Values, Std_Devs : Real_Array; Ends : End_Condition;
      Correlation : Matrix := No_Correlation) return Propagated_Set;

   --  Radial and hoop stress of a shrink-fitted cylinder (open ends, one material when a
   --  pressure is given). Inputs: Interference, P_I, P_O, R_I, R_C, R_O, E_Inner, Nu_Inner,
   --  E_Outer, Nu_Outer, R. Outputs: 1 radial, 2 hoop.
   function Compound_Cylinder_Stresses
     (Interference, P_I, P_O, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer, R : Real)
      return Compound_Result;
   function Compound_Cylinder_Stresses_U
     (Interference, P_I, P_O, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer, R : Measured)
      return Propagated_Set;
   function Compound_Cylinder_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

end Ricemath_Pressure.Cylinder;
