--  The functions of the Rust module thickness (formulas for the wall thickness and the pressure of shells).
--  Units: Pa, m, N, rad. Each function has a plain call, a _U call and a _Propagate call
--  (values, standard deviations, optional correlation matrix, gradient). These are calculation aids:
--  they do not show that a vessel meets a code. The corrosion allowance is not added.
--  The array calls (_batch) are not in Ada: use a loop.

package Ricemath_Pressure.Thickness is

   type Cover_Edge is (Clamped, Free_Turning);

   type Head_Stresses_Result is record
      Status : Outcome;
      Crown : Real := 0.0;
      Equator_Meridian : Real := 0.0;
      Equator_Hoop : Real := 0.0;
   end record;

   type Cone_Stresses_Result is record
      Status : Outcome;
      Hoop : Real := 0.0;
      Meridian : Real := 0.0;
   end record;

   type Opening_Result is record
      Status : Outcome;
      Removed : Real := 0.0;
      Shell : Real := 0.0;
      Nozzle : Real := 0.0;
      Extra : Real := 0.0;
      Spare : Real := 0.0;
      Difference : Real := 0.0;
   end record;

   type Bolt_Result is record
      Status : Outcome;
      Operating : Real := 0.0;
      Seating : Real := 0.0;
      Governing : Real := 0.0;
      Bolt_Area : Real := 0.0;
   end record;

   --  Wall thickness t in m of a cylinder (hoop stress of Lame at the bore is S E). Inputs: P, R, S, E.
   function Cylinder_Thickness_Hoop (P, R, S, E : Real) return Real_Result;
   function Cylinder_Thickness_Hoop_U (P, R, S, E : Measured) return Uncertain_Result;
   function Cylinder_Thickness_Hoop_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Pressure in Pa of a cylinder of inner radius R and wall T (hoop stress). Inputs: T, R, S, E.
   function Cylinder_Pressure_Hoop (T, R, S, E : Real) return Real_Result;
   function Cylinder_Pressure_Hoop_U (T, R, S, E : Measured) return Uncertain_Result;
   function Cylinder_Pressure_Hoop_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Wall thickness t in m of a closed-end cylinder (axial stress). Inputs: P, R, S, E.
   function Cylinder_Thickness_Axial (P, R, S, E : Real) return Real_Result;
   function Cylinder_Thickness_Axial_U (P, R, S, E : Measured) return Uncertain_Result;
   function Cylinder_Thickness_Axial_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Pressure in Pa of a closed-end cylinder. Inputs: T, R, S, E.
   function Cylinder_Pressure_Axial (T, R, S, E : Real) return Real_Result;
   function Cylinder_Pressure_Axial_U (T, R, S, E : Measured) return Uncertain_Result;
   function Cylinder_Pressure_Axial_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Wall thickness t in m of a sphere or hemispherical head. Inputs: P, R, S, E.
   function Sphere_Thickness (P, R, S, E : Real) return Real_Result;
   function Sphere_Thickness_U (P, R, S, E : Measured) return Uncertain_Result;
   function Sphere_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Pressure in Pa of a sphere of inner radius R and wall T. Inputs: T, R, S, E.
   function Sphere_Pressure (T, R, S, E : Real) return Real_Result;
   function Sphere_Pressure_U (T, R, S, E : Measured) return Uncertain_Result;
   function Sphere_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Wall thickness in m of an ellipsoidal head (semi-axes A, B in m). Inputs: P, A, B, S, E.
   function Ellipsoidal_Head_Thickness (P, A, B, S, E : Real) return Real_Result;
   function Ellipsoidal_Head_Thickness_U (P, A, B, S, E : Measured) return Uncertain_Result;
   function Ellipsoidal_Head_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Pressure in Pa of an ellipsoidal head. Inputs: T, A, B, S, E.
   function Ellipsoidal_Head_Pressure (T, A, B, S, E : Real) return Real_Result;
   function Ellipsoidal_Head_Pressure_U (T, A, B, S, E : Measured) return Uncertain_Result;
   function Ellipsoidal_Head_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Wall thickness in m of a conical shell (half angle Alpha in rad). Inputs: P, R, S, E, Alpha.
   function Conical_Shell_Thickness (P, R, S, E, Alpha : Real) return Real_Result;
   function Conical_Shell_Thickness_U (P, R, S, E, Alpha : Measured) return Uncertain_Result;
   function Conical_Shell_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Pressure in Pa of a conical shell. Inputs: T, R, S, E, Alpha.
   function Conical_Shell_Pressure (T, R, S, E, Alpha : Real) return Real_Result;
   function Conical_Shell_Pressure_U (T, R, S, E, Alpha : Measured) return Uncertain_Result;
   function Conical_Shell_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Thickness in m of a flat circular cover of radius A. Inputs: P, A, S, E, Nu.
   function Flat_Circular_Cover_Thickness (P, A, S, E, Nu : Real; Edge : Cover_Edge) return Real_Result;
   function Flat_Circular_Cover_Thickness_U (P, A, S, E, Nu : Measured; Edge : Cover_Edge) return Uncertain_Result;
   function Flat_Circular_Cover_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Edge : Cover_Edge; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Pressure in Pa of a flat circular cover. Inputs: T, A, S, E, Nu.
   function Flat_Circular_Cover_Pressure (T, A, S, E, Nu : Real; Edge : Cover_Edge) return Real_Result;
   function Flat_Circular_Cover_Pressure_U (T, A, S, E, Nu : Measured; Edge : Cover_Edge) return Uncertain_Result;
   function Flat_Circular_Cover_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Edge : Cover_Edge; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Membrane stresses in Pa of an ellipsoidal head. Inputs: P, A, B, T. Outputs of _U and _Propagate: 1 crown, 2 equator meridian, 3 equator hoop.
   function Ellipsoidal_Head_Stresses (P, A, B, T : Real) return Head_Stresses_Result;
   function Ellipsoidal_Head_Stresses_U (P, A, B, T : Measured) return Propagated_Set;
   function Ellipsoidal_Head_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

   --  Membrane stresses in Pa of a conical shell. Inputs: P, R, T, Alpha. Outputs: 1 hoop, 2 meridian.
   function Conical_Shell_Stresses (P, R, T, Alpha : Real) return Cone_Stresses_Result;
   function Conical_Shell_Stresses_U (P, R, T, Alpha : Measured) return Propagated_Set;
   function Conical_Shell_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

   --  Areas in m^2 of an opening. Inputs: D, T_R, T, Width, T_N, T_RN, Height, Extra. Outputs: 1 removed, 2 shell, 3 nozzle, 4 extra, 5 spare, 6 difference.
   function Opening_Area_Balance (D, T_R, T, Width, T_N, T_RN, Height, Extra : Real) return Opening_Result;
   function Opening_Area_Balance_U (D, T_R, T, Width, T_N, T_RN, Height, Extra : Measured) return Propagated_Set;
   function Opening_Area_Balance_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

   --  Bolt loads in N and bolt area in m^2. Inputs: G, B, P, Gasket_Stress_Operation, Gasket_Stress_Seating, Bolt_Stress. Outputs: 1 operating, 2 seating, 3 governing, 4 bolt area.
   function Flange_Bolt_Loads (G, B, P, Gasket_Stress_Operation, Gasket_Stress_Seating, Bolt_Stress : Real) return Bolt_Result;
   function Flange_Bolt_Loads_U (G, B, P, Gasket_Stress_Operation, Gasket_Stress_Seating, Bolt_Stress : Measured) return Propagated_Set;
   function Flange_Bolt_Loads_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

end Ricemath_Pressure.Thickness;
