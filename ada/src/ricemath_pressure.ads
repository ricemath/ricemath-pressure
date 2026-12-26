--  Pressure vessel and piping formulas. A function gives a result record
--  with a status, the argument that caused an error, and the reason.
--  No function raises an exception for a bad input.
package Ricemath_Pressure is
   pragma Pure;

   type Status is (Ok, Out_Of_Range, Not_Finite, Bad_Setting);

   subtype Name is String (1 .. 3);
   --  Argument names have at most 3 characters (padded with spaces).

   function Reason (S : Status) return String;
   --  Plain words for a status.
end Ricemath_Pressure;
