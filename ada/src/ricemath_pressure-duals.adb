with Ada.Numerics.Long_Elementary_Functions;

package body Ricemath_Pressure.Duals is

   function K (X : Real) return Dual is ((V => X, D => (others => 0.0)));

   function Var (X : Real; I : Index) return Dual is
      R : Dual := (V => X, D => (others => 0.0));
   begin
      R.D (I) := 1.0;
      return R;
   end Var;

   function "+" (A, B : Dual) return Dual is
      R : Dual;
   begin
      R.V := A.V + B.V;
      for I in Index loop
         R.D (I) := A.D (I) + B.D (I);
      end loop;
      return R;
   end "+";

   function "-" (A, B : Dual) return Dual is
      R : Dual;
   begin
      R.V := A.V - B.V;
      for I in Index loop
         R.D (I) := A.D (I) - B.D (I);
      end loop;
      return R;
   end "-";

   function "*" (A, B : Dual) return Dual is
      R : Dual;
   begin
      R.V := A.V * B.V;
      for I in Index loop
         R.D (I) := A.D (I) * B.V + A.V * B.D (I);
      end loop;
      return R;
   end "*";

   function "/" (A, B : Dual) return Dual is
      R : Dual;
   begin
      R.V := A.V / B.V;
      for I in Index loop
         R.D (I) := (A.D (I) - R.V * B.D (I)) / B.V;
      end loop;
      return R;
   end "/";

   function Ln (A : Dual) return Dual is
      R : Dual;
   begin
      R.V := Ada.Numerics.Long_Elementary_Functions.Log (A.V);
      for I in Index loop
         R.D (I) := A.D (I) / A.V;
      end loop;
      return R;
   end Ln;

end Ricemath_Pressure.Duals;
