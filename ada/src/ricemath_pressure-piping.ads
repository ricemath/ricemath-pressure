--  Pipes and saddles: wall thickness under pressure, stresses of a piping system and
--  the bending of a vessel on two saddles. SI units: Pa, m, N, N m. These are calculation
--  aids; they do not show that a pipe meets a code. No function uses a setting.
--
--  Each function has a plain call, a _U call and a _Propagate call (values, standard
--  deviations, optional correlation matrix, gradient). The inputs of _Propagate are in the
--  order of the plain call. The array calls (_batch) are Not in Ada: use a loop.

package Ricemath_Pressure.Piping is

   --  Wall thickness in m of a straight pipe under the pressure P (0 <= P < S):
   --  t = D_O / 2 (1 - sqrt ((S - P) / (S + P))). Inputs: P, D_O, S.
   function Pipe_Pressure_Thickness (P, D_O, S : Real) return Real_Result;
   function Pipe_Pressure_Thickness_U (P, D_O, S : Measured) return Uncertain_Result;
   function Pipe_Pressure_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The simple form P D_O / (2 S) in m. Inputs: P, D_O, S.
   function Pipe_Pressure_Thickness_Simple (P, D_O, S : Real) return Real_Result;
   function Pipe_Pressure_Thickness_Simple_U (P, D_O, S : Measured) return Uncertain_Result;
   function Pipe_Pressure_Thickness_Simple_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The pressure in Pa that a wall of thickness T carries (the inverse of
   --  Pipe_Pressure_Thickness), with 2 T < D_O. Inputs: T, D_O, S.
   function Pipe_Pressure_From_Thickness (T, D_O, S : Real) return Real_Result;
   function Pipe_Pressure_From_Thickness_U (T, D_O, S : Measured) return Uncertain_Result;
   function Pipe_Pressure_From_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The thickness T + C in m with the allowances C. Inputs: T, C.
   function Pipe_Thickness_With_Allowances (T, C : Real) return Real_Result;
   function Pipe_Thickness_With_Allowances_U (T, C : Measured) return Uncertain_Result;
   function Pipe_Thickness_With_Allowances_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The thickness to order in m: T_M / (1 - Tol), with 0 <= Tol < 1. Inputs: T_M, Tol.
   function Pipe_Order_Thickness (T_M, Tol : Real) return Real_Result;
   function Pipe_Order_Thickness_U (T_M, Tol : Measured) return Uncertain_Result;
   function Pipe_Order_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The resultant bending stress in Pa: sqrt ((I_In M_In)^2 + (I_Out M_Out)^2) / Z.
   --  Inputs: M_In, M_Out, I_In, I_Out, Z. The _U and _Propagate calls give Unavailable
   --  at the point where the root is 0.
   function Pipe_Bending_Stress (M_In, M_Out, I_In, I_Out, Z : Real) return Real_Result;
   function Pipe_Bending_Stress_U (M_In, M_Out, I_In, I_Out, Z : Measured) return Uncertain_Result;
   function Pipe_Bending_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The torsion stress M_T / (2 Z) in Pa. Inputs: M_T, Z.
   function Pipe_Torsion_Stress (M_T, Z : Real) return Real_Result;
   function Pipe_Torsion_Stress_U (M_T, Z : Measured) return Uncertain_Result;
   function Pipe_Torsion_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The displacement stress range in Pa: sqrt ((|S_A| + S_B)^2 + 4 S_T^2).
   --  Inputs: S_A, S_B, S_T.
   function Pipe_Displacement_Stress (S_A, S_B, S_T : Real) return Real_Result;
   function Pipe_Displacement_Stress_U (S_A, S_B, S_T : Measured) return Uncertain_Result;
   function Pipe_Displacement_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The sustained stress in Pa from pressure, axial force, bending and torsion.
   --  Inputs: P, D, T, F_Axial, M_In, M_Out, M_T, I_In, I_Out, Area, Z.
   function Pipe_Sustained_Stress
     (P, D, T, F_Axial, M_In, M_Out, M_T, I_In, I_Out, Area, Z : Real) return Real_Result;
   function Pipe_Sustained_Stress_U
     (P, D, T, F_Axial, M_In, M_Out, M_T, I_In, I_Out, Area, Z : Measured)
      return Uncertain_Result;
   function Pipe_Sustained_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The check of the sustained stress S_L against the allowable stress S_H:
   --  Ratio = S_L / S_H (no unit) and Margin = S_H - S_L in Pa. Inputs: S_L, S_H.
   type Check_Result is record
      Status : Outcome;
      Ratio  : Real := 0.0;
      Margin : Real := 0.0;
   end record;

   function Pipe_Sustained_Check (S_L, S_H : Real) return Check_Result;
   --  Outputs (1) = ratio, Outputs (2) = margin.
   function Pipe_Sustained_Check_U (S_L, S_H : Measured) return Propagated_Set;
   function Pipe_Sustained_Check_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

   --  The bending moments in N m of a vessel on two saddles: at midspan (positive) and
   --  at the saddle. Inputs: Q (load for each length), L, R, H, A.
   type Moments_Result is record
      Status  : Outcome;
      Midspan : Real := 0.0;
      Saddle  : Real := 0.0;
   end record;

   function Saddle_Bending_Moments (Q, L, R, H, A : Real) return Moments_Result;
   --  Outputs (1) = midspan, Outputs (2) = saddle.
   function Saddle_Bending_Moments_U (Q, L, R, H, A : Measured) return Propagated_Set;
   function Saddle_Bending_Moments_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set;

   --  The longitudinal stress M / (K1 pi R^2 T) in Pa at a saddle. Inputs: M, R, T, K1.
   function Saddle_Longitudinal_Stress (M, R, T, K1 : Real) return Real_Result;
   function Saddle_Longitudinal_Stress_U (M, R, T, K1 : Measured) return Uncertain_Result;
   function Saddle_Longitudinal_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

   --  The shear stress V / (pi R T) in Pa at a saddle. Inputs: V, R, T.
   function Saddle_Shear_Stress (V, R, T : Real) return Real_Result;
   function Saddle_Shear_Stress_U (V, R, T : Measured) return Uncertain_Result;
   function Saddle_Shear_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result;

end Ricemath_Pressure.Piping;
