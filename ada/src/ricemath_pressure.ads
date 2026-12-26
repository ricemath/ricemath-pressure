--  The ricemath_pressure library: formulas for vessels and pipes under pressure.
--
--  This package holds the types that every function uses. SI units everywhere.
--  A function never raises an exception for a bad input: it gives a result record
--  whose Status tells what happened (see Outcome).

with Ada.Strings.Bounded;

package Ricemath_Pressure is

   subtype Real is Long_Float;

   --  The machine epsilon of Real. The library uses the model epsilon only.
   Machine_Epsilon : constant Real := Real'Model_Epsilon;

   Max_Inputs  : constant := 16;
   Max_Outputs : constant := 6;

   type Real_Array is array (Positive range <>) of Real;
   type Matrix is array (Positive range <>, Positive range <>) of Real;

   --  Give this as the correlation argument to say "the inputs are independent".
   No_Correlation : constant Matrix (1 .. 0, 1 .. 0) := (others => (others => 0.0));

   ---------------------------------------------------------------------------
   --  Errors

   type Status_Kind is
     (Ok,
      Out_Of_Range,      --  an argument is outside its range
      Not_Finite,        --  the result is not a finite number
      Bad_Setting,       --  a setting is not valid
      Bad_Std_Dev,       --  a standard deviation is negative, infinite or NaN
      Bad_Correlation,   --  the correlation matrix is refused
      Unavailable);      --  one output cannot be given

   package Names is new Ada.Strings.Bounded.Generic_Bounded_Length (Max => 64);

   --  The status of a call, the name of the argument and the reason.
   type Outcome is record
      Status   : Status_Kind := Ok;
      Argument : Names.Bounded_String := Names.Null_Bounded_String;
      Reason   : Names.Bounded_String := Names.Null_Bounded_String;
   end record;

   Success : constant Outcome := (others => <>);

   --  The text of an outcome (the same words as the Rust library and the other languages).
   function Image (Item : Outcome) return String;

   function Failure
     (Status : Status_Kind; Argument : String := ""; Reason : String := "")
      return Outcome;

   ---------------------------------------------------------------------------
   --  Numbers with a standard deviation (spec/uncertainty.md)

   type Measured is record
      Value   : Real := 0.0;
      Std_Dev : Real := 0.0;   --  0 means the number is exact
   end record;

   function Exact (Value : Real) return Measured is ((Value => Value, Std_Dev => 0.0));

   type Measured_Result is record
      Status : Outcome;
      Item   : Measured;
   end record;

   --  Std_Dev must be finite and not negative; else Status is Bad_Std_Dev.
   function Make_Measured (Value, Std_Dev : Real) return Measured_Result;

   type Warning_Kind is (No_Warning, Near_Limit, Outside_Calibration);

   type Uncertain is record
      Value         : Real := 0.0;
      Std_Dev       : Real := 0.0;
      Warning       : Warning_Kind := No_Warning;
      Warning_Input : Names.Bounded_String := Names.Null_Bounded_String;
   end record;

   --  The result of a plain call.
   type Real_Result is record
      Status : Outcome;
      Value  : Real := 0.0;
   end record;

   --  The result of a _u call with one output.
   type Uncertain_Result is record
      Status : Outcome;
      Item   : Uncertain;
   end record;

   --  The result of a _propagate call with one output.
   --  Gradient (1 .. Count) holds the partial derivative for each input.
   type Propagated_Result is record
      Status   : Outcome;
      Output   : Uncertain;
      Count    : Natural := 0;
      Gradient : Real_Array (1 .. Max_Inputs) := (others => 0.0);
   end record;

   --  One output of a function with several outputs: a value or "unavailable".
   type Field is record
      Available : Boolean := False;
      Reason    : Names.Bounded_String := Names.Null_Bounded_String;
      Item      : Uncertain;
   end record;

   type Field_Array is array (Positive range <>) of Field;

   --  The result of a _propagate call with several outputs.
   --  Gradient (K, I) is the derivative of output K for input I.
   type Propagated_Set is record
      Status   : Outcome;
      Outputs  : Field_Array (1 .. Max_Outputs);
      Gradient : Matrix (1 .. Max_Outputs, 1 .. Max_Inputs) := (others => (others => 0.0));
   end record;

   function Is_Finite (X : Real) return Boolean is (X = X and then abs X <= Real'Last);

end Ricemath_Pressure;
