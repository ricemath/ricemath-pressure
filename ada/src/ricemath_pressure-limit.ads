--  Limits of thick cylinders and unsupported length. Pressures and stresses in Pa, lengths in m.
--  The material is elastic and perfectly plastic. No function uses a setting.
--
--  Each function has a plain call, a _U call and a _Propagate call (values, standard
--  deviations, optional correlation matrix, gradient), except Largest_Unsupported_Length,
--  which has a plain call only.

package Ricemath_Pressure.Limit is

   --  The yield criterion of a cylinder: Tresca (k = 1/2) or von Mises for a wall that
   --  does not get longer (closed ends, k = 1/sqrt 3).
   type Criterion is (Tresca, Von_Mises_Closed_Ends);

   type Length_Kind is (Any_Length, Length_Value);

   --  Any_Length: the long-tube pressure is enough. Length_Value: Length is the largest
   --  unsupported length in m.
   type Length_Result is record
      Status : Outcome;
      Kind   : Length_Kind := Any_Length;
      Length : Real := 0.0;
   end record;

   --  L = D (2.42 E (t/D)^2.5 / ((1 - nu^2)^0.75 q) + 0.45 sqrt (t/D)), q = P Design_Factor.
   --  P and Design_Factor are above 0; the other arguments are as in External_Collapse_Finite.
   function Largest_Unsupported_Length (P, E, Nu, T, D, Design_Factor : Real) return Length_Result;

   --  p = k Sy (1 - c^2/r_o^2 + 2 ln (c/r_i)) in Pa. R_I < R_O and R_I <= C <= R_O.
   --  Inputs of _Propagate: R_I, R_O, C, Sy.
   function Autofrettage_Pressure (R_I, R_O, C, Sy : Real; How : Criterion) return Real_Result;
   function Autofrettage_Pressure_U
     (R_I, R_O, C, Sy : Measured; How : Criterion) return Uncertain_Result;
   function Autofrettage_Pressure_Propagate
     (Values, Std_Devs : Real_Array; How : Criterion; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  p = 2 k Sy ln (r_o/r_i) in Pa, the pressure at which the whole wall is plastic.
   --  It is not a burst pressure. Inputs of _Propagate: R_I, R_O, Sy.
   function Full_Yield_Pressure (R_I, R_O, Sy : Real; How : Criterion) return Real_Result;
   function Full_Yield_Pressure_U
     (R_I, R_O, Sy : Measured; How : Criterion) return Uncertain_Result;
   function Full_Yield_Pressure_Propagate
     (Values, Std_Devs : Real_Array; How : Criterion; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The residual stresses in Pa at radius R after autofrettage to C and release.
   --  Bore_Reyields is true when the bore yields again in compression on unloading.
   type Residual_Result is record
      Status         : Outcome;
      Radial         : Real := 0.0;
      Hoop           : Real := 0.0;
      Bore_Reyields  : Boolean := False;
   end record;

   function Autofrettage_Residual_Stresses
     (R_I, R_O, C, Sy : Real; How : Criterion; R : Real) return Residual_Result;
   --  Outputs (1) = radial, Outputs (2) = hoop. Inputs of _Propagate: R_I, R_O, C, Sy, R.
   function Autofrettage_Residual_Stresses_U
     (R_I, R_O, C, Sy : Measured; How : Criterion; R : Measured) return Propagated_Set;
   function Autofrettage_Residual_Stresses_Propagate
     (Values, Std_Devs : Real_Array; How : Criterion; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

   --  Thermal stresses in Pa at radius R of a long thick cylinder with free ends and a
   --  steady heat flow, with Dt = T_i - T_o in K (any sign).
   type Thermal_Result is record
      Status : Outcome;
      Radial : Real := 0.0;
      Hoop   : Real := 0.0;
      Axial  : Real := 0.0;
   end record;

   function Thick_Cylinder_Thermal_Stress
     (E, Alpha, Nu, R_I, R_O, Dt, R : Real) return Thermal_Result;
   --  Outputs (1) = radial, (2) = hoop, (3) = axial. Inputs of _Propagate:
   --  E, Alpha, Nu, R_I, R_O, Dt, R.
   function Thick_Cylinder_Thermal_Stress_U
     (E, Alpha, Nu, R_I, R_O, Dt, R : Measured) return Propagated_Set;
   function Thick_Cylinder_Thermal_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

end Ricemath_Pressure.Limit;
