with Ada.Strings.Bounded;

--  ricemath_pressure: formulas for vessels and pipes under pressure (SI units).
--  A function gives a result record with a status, the argument and the reason.
--  No function raises an exception for a bad input.
package Ricemath_Pressure is

   subtype Real is Long_Float;

   --  The machine epsilon of Real. Always the model epsilon, never Real'Epsilon.
   Machine_Epsilon : constant Real := Real'Model_Epsilon;

   type Vector is array (Positive range <>) of Real;
   type Matrix is array (Positive range <>, Positive range <>) of Real;

   --  The value of a correlation parameter that means "no correlation matrix".
   No_Matrix : constant Matrix (1 .. 0, 1 .. 0) := [others => [others => 0.0]];

   --  The kinds of status. They match the codes of the C header.
   type Status_Kind is
     (Ok, Out_Of_Range, Not_Finite, Bad_Setting, Bad_Std_Dev, Bad_Correlation, Unavailable);

   package Texts is new Ada.Strings.Bounded.Generic_Bounded_Length (Max => 96);

   --  The first part of each result: the status, the argument that broke a rule, and the reason.
   type Outcome is tagged record
      Status   : Status_Kind := Ok;
      Argument : Texts.Bounded_String := Texts.Null_Bounded_String;
      Reason   : Texts.Bounded_String := Texts.Null_Bounded_String;
   end record;

   --  A result with one number.
   type Result is new Outcome with record
      Value : Real := 0.0;
   end record;

   --  Set a failure in a result.
   procedure Fail (Item : in out Outcome'Class; Status : Status_Kind; Argument : String);

   function Image (Status : Status_Kind) return String;

   function Is_Finite (X : Real) return Boolean is (X = X and then abs X <= Real'Last);

   --  The names of the functions that this port holds (the C names, without the prefix).
   type Name_List is array (Positive range <>) of access constant String;
   function Implemented return Name_List;

end Ricemath_Pressure;
