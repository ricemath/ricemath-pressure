--  The helpers that the plain, _U and _Propagate calls of a module share.

with Ricemath_Pressure.Engine; use Ricemath_Pressure.Engine;

package Ricemath_Pressure.Forms is

   --  The result of an evaluation with one output.
   function Plain (Eval : Evaluator; Values : Real_Array) return Real_Result;

   --  The _Propagate call of a function with one output.
   function Propagate_Single
     (Eval : Evaluator; Input_Names : Name_Array; Ranges : Range_Array;
      Values, Std_Devs : Real_Array; Correlation : Matrix) return Propagated_Result;

   function To_U (P : Propagated_Result) return Uncertain_Result;

   --  An evaluation that failed before the arithmetic.
   function Failed (Status : Outcome; N, M : Natural) return Evaluation;

   --  An evaluation with one output and N inputs from a value and a gradient.
   function One_Output
     (Value : Real; Gradient : Real_Array; Argument : String) return Evaluation;

end Ricemath_Pressure.Forms;
