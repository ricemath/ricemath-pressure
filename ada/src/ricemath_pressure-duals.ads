--  A number with its derivatives for up to 7 inputs (forward mode).

package Ricemath_Pressure.Duals is

   subtype Index is Positive range 1 .. 7;

   type Dual is record
      V : Real := 0.0;
      D : Real_Array (Index) := (others => 0.0);
   end record;

   function K (X : Real) return Dual;                 --  a constant
   function Var (X : Real; I : Index) return Dual;    --  input number I

   function "+" (A, B : Dual) return Dual;
   function "-" (A, B : Dual) return Dual;
   function "*" (A, B : Dual) return Dual;
   function "/" (A, B : Dual) return Dual;
   function Ln (A : Dual) return Dual;

end Ricemath_Pressure.Duals;
