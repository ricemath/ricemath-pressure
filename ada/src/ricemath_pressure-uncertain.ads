--  Uncertain numbers: the rules of spec/uncertainty.md (standard deviations, correlation, note).
package Ricemath_Pressure.Uncertain is

   --  A value with a standard deviation. Standard deviation 0.0 is an exact number.
   type Measured is record
      Value   : Real := 0.0;
      Std_Dev : Real := 0.0;
   end record;

   type Measured_Array is array (Positive range <>) of Measured;

   function Exact (Value : Real) return Measured is ((Value => Value, Std_Dev => 0.0));

   type Measured_Result is new Outcome with record
      Item : Measured;
   end record;

   --  Make a Measured. The standard deviation must be finite and not negative.
   function Make (Value : Real; Std_Dev : Real) return Measured_Result;

   --  A result with its standard deviation.
   type Uncertain_Result is new Outcome with record
      Value   : Real := 0.0;
      Std_Dev : Real := 0.0;
   end record;

   --  The result of a _propagate function: the output and its gradient.
   type Propagated (N : Natural) is new Outcome with record
      Value    : Real := 0.0;
      Std_Dev  : Real := 0.0;
      Gradient : Vector (1 .. N) := [others => 0.0];
   end record;

   --  The values of a function and the gradient of each output.
   type Eval (N_Out : Natural; N_In : Natural) is new Outcome with record
      Value    : Vector (1 .. N_Out) := [others => 0.0];
      Gradient : Matrix (1 .. N_Out, 1 .. N_In) := [others => [others => 0.0]];
   end record;

   type Evaluator is access function (Values : Vector) return Eval;

   --  Check that the Eval has only finite numbers.
   procedure Check_Finite (Item : in out Eval; Argument : String);

   --  Propagate for output Index of Evaluate. Names is a comma list of the names of the inputs.
   function Propagate
     (Names       : String;
      Evaluate    : Evaluator;
      Index       : Positive;
      Values      : Vector;
      Std_Devs    : Vector;
      Correlation : Matrix := No_Matrix) return Propagated;

   --  The _u form: one output of Evaluate with measured inputs.
   function Measured_Call
     (Names    : String;
      Evaluate : Evaluator;
      Index    : Positive;
      Inputs   : Measured_Array) return Uncertain_Result;

end Ricemath_Pressure.Uncertain;
