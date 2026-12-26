--  External collapse pressure of a thin tube (formula [9] of the Rust module external).
--  E in Pa, T, D and Length in m. Each function has a plain call, a _U call and a
--  _Propagate call (values, standard deviations, optional correlation matrix, gradient).

package Ricemath_Pressure.External is

   type Collapse_Mode is (Long_Tube, Finite_Length);

   type Collapse_Result is record
      Status    : Outcome;
      Pressure  : Real := 0.0;
      Governing : Collapse_Mode := Long_Tube;
   end record;

   --  Collapse pressure in Pa of a long tube: 2 E / (1 - nu^2) (t/d)^3.
   --  Inputs of _Propagate: E, Nu, T, D.
   function External_Collapse_Long (E, Nu, T, D : Real) return Real_Result;
   function External_Collapse_Long_U (E, Nu, T, D : Measured) return Uncertain_Result;
   function External_Collapse_Long_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  Collapse pressure in Pa of a tube of finite length. Inputs: E, Nu, T, D, Length.
   function External_Collapse_Finite (E, Nu, T, D, Length : Real) return Real_Result;
   function External_Collapse_Finite_U (E, Nu, T, D, Length : Measured) return Uncertain_Result;
   function External_Collapse_Finite_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The larger collapse pressure of the two and the mode that governs.
   function External_Collapse (E, Nu, T, D, Length : Real) return Collapse_Result;

   --  The hoop strain at collapse with E = 1 (E cancels). Inputs: Nu, D, T, Length.
   function External_Strain_Factor (Nu, D, T, Length : Real) return Real_Result;
   function External_Strain_Factor_U (Nu, D, T, Length : Measured) return Uncertain_Result;
   function External_Strain_Factor_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

end Ricemath_Pressure.External;
