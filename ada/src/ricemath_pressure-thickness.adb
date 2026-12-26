with Ada.Numerics.Generic_Elementary_Functions;

package body Ricemath_Pressure.Thickness is

   package Fn is new Ada.Numerics.Generic_Elementary_Functions (Real);

   --  Real'Model_Epsilon is the machine epsilon of this library
   --  (never Real'Epsilon).
   Tiny : constant Real := Real'Model_Epsilon;
   pragma Unreferenced (Tiny);

   function Finite (X : Real) return Boolean is
     (X = X and then abs X <= Real'Last);

   function Fail (S : Status; Arg : String) return Result is
      R : Result;
   begin
      R.State := S;
      R.Argument := Arg & (1 .. Name'Length - Arg'Length => ' ');
      return R;
   end Fail;

   function Done (V : Real; Arg : String) return Result is
   begin
      if not Finite (V) then
         return Fail (Not_Finite, Arg);
      end if;
      return (State => Ok, Argument => "   ", Value => V);
   end Done;

   function Pos (X : Real) return Boolean is (Finite (X) and then X > 0.0);
   function Nonneg (X : Real) return Boolean is (Finite (X) and then X >= 0.0);
   function Eff (X : Real) return Boolean is
     (Finite (X) and then X > 0.0 and then X <= 1.0);

   --  Check the four arguments in the order of the Rust code.
   --  Return the name of the first bad one, or "" when all are good.
   function Check (X1 : Real; N1 : String; R, S, E : Real) return String is
   begin
      if not Nonneg (X1) then
         return N1;
      elsif not Pos (R) then
         return "r";
      elsif not Pos (S) then
         return "s";
      elsif not Eff (E) then
         return "e";
      end if;
      return "";
   end Check;

   function Cbrt (X : Real) return Real is
      Y : Real;
   begin
      if X = 0.0 then
         return 0.0;
      end if;
      Y := Fn."**" (X, 1.0 / 3.0);
      Y := Y - (Y * Y * Y - X) / (3.0 * Y * Y);
      return Y;
   end Cbrt;

   function Cylinder_Thickness_Hoop (P, R, S, E : Real) return Result is
      Bad : constant String := Check (P, "p", R, S, E);
   begin
      if Bad /= "" then
         return Fail (Out_Of_Range, Bad);
      end if;
      declare
         W  : constant Real := S * E;
      begin
         if P >= W then
            return Fail (Out_Of_Range, "p");
         end if;
         declare
            Sq : constant Real := Fn.Sqrt ((W + P) / (W - P));
            F  : constant Real := 2.0 * P / ((W - P) * (Sq + 1.0));
         begin
            return Done (R * F, "p");
         end;
      end;
   end Cylinder_Thickness_Hoop;

   function Cylinder_Pressure_Hoop (T, R, S, E : Real) return Result is
      Bad : constant String := Check (T, "t", R, S, E);
   begin
      if Bad /= "" then
         return Fail (Out_Of_Range, Bad);
      end if;
      declare
         X : constant Real := T / R;
         Y : constant Real := X * (X + 2.0);
      begin
         return Done (S * E * (Y / (Y + 2.0)), "t");
      end;
   end Cylinder_Pressure_Hoop;

   function Cylinder_Thickness_Axial (P, R, S, E : Real) return Result is
      Bad : constant String := Check (P, "p", R, S, E);
   begin
      if Bad /= "" then
         return Fail (Out_Of_Range, Bad);
      end if;
      declare
         W  : constant Real := S * E;
         Sq : constant Real := Fn.Sqrt (1.0 + P / W);
      begin
         return Done (R * ((P / W) / (Sq + 1.0)), "p");
      end;
   end Cylinder_Thickness_Axial;

   function Cylinder_Pressure_Axial (T, R, S, E : Real) return Result is
      Bad : constant String := Check (T, "t", R, S, E);
   begin
      if Bad /= "" then
         return Fail (Out_Of_Range, Bad);
      end if;
      declare
         X : constant Real := T / R;
      begin
         return Done (S * E * (X * (X + 2.0)), "t");
      end;
   end Cylinder_Pressure_Axial;

   function Sphere_Thickness (P, R, S, E : Real) return Result is
      Bad : constant String := Check (P, "p", R, S, E);
   begin
      if Bad /= "" then
         return Fail (Out_Of_Range, Bad);
      end if;
      declare
         W : constant Real := S * E;
      begin
         if P >= 2.0 * W then
            return Fail (Out_Of_Range, "p");
         end if;
         declare
            Q : constant Real := 2.0 * W - P;
            K : constant Real := Cbrt (2.0 * (W + P) / Q);
            F : constant Real := 3.0 * P / (Q * (K * K + K + 1.0));
         begin
            return Done (R * F, "p");
         end;
      end;
   end Sphere_Thickness;

   function Sphere_Pressure (T, R, S, E : Real) return Result is
      Bad : constant String := Check (T, "t", R, S, E);
   begin
      if Bad /= "" then
         return Fail (Out_Of_Range, Bad);
      end if;
      declare
         X : constant Real := T / R;
         N : constant Real := X * (X * X + 3.0 * X + 3.0);
      begin
         return Done (S * E * (2.0 * N / (N + 3.0)), "t");
      end;
   end Sphere_Pressure;

end Ricemath_Pressure.Thickness;
