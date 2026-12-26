--  The shared engine of the _u and _propagate forms (spec/uncertainty.md section 3).
--
--  A function gives an Evaluation (values and gradients). Propagate checks the standard
--  deviations and the correlation matrix, and gives the standard deviation of each output.

package Ricemath_Pressure.Engine is

   type Range_Pair is record
      Low  : Real;
      High : Real;
   end record;

   type Range_Array is array (Positive range <>) of Range_Pair;
   type Name_Array is array (Positive range <>) of Names.Bounded_String;
   type Flag_Array is array (1 .. Max_Outputs) of Boolean;
   type Reason_Array is array (1 .. Max_Outputs) of Names.Bounded_String;

   Any_Value : constant Range_Pair := (Low => -Real'Last, High => Real'Last);
   Positive_Value : constant Range_Pair := (Low => 0.0, High => Real'Last);

   --  Values and gradients of an evaluation with N inputs and M outputs.
   type Evaluation is record
      Status         : Outcome;
      N              : Natural := 0;
      M              : Natural := 0;
      V              : Real_Array (1 .. Max_Outputs) := (others => 0.0);
      G              : Matrix (1 .. Max_Outputs, 1 .. Max_Inputs) := (others => (others => 0.0));
      Not_Available  : Flag_Array := (others => False);
      Unavail_Reason : Reason_Array := (others => Names.Null_Bounded_String);
   end record;

   type Evaluator is access function (Values : Real_Array) return Evaluation;

   function Name (Text : String) return Names.Bounded_String;

   --  The checks that the functions share. They give Success or an Out_Of_Range outcome.
   function Need_Finite (X : Real; Argument : String) return Outcome;
   function Need_Positive (X : Real; Argument : String) return Outcome;

   --  An evaluation whose values or gradients are not finite is a Not_Finite error.
   function Finite_Or_Error (Item : Evaluation; Argument : String) return Evaluation;

   function Propagate
     (Input_Names : Name_Array;
      Ranges      : Range_Array;
      Values      : Real_Array;
      Std_Devs    : Real_Array;
      Correlation : Matrix;
      Eval        : Evaluator) return Propagated_Set;
   --  All arrays start at index 1 and have one entry for each input. A wrong shape
   --  gives Out_Of_Range for "values", "std_devs" or Bad_Correlation, never an exception.

end Ricemath_Pressure.Engine;
