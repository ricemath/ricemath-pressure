with Ada.Numerics.Long_Elementary_Functions;

package body Ricemath_Pressure.Uncertain is

   use Ada.Numerics.Long_Elementary_Functions;

   function Make (Value : Real; Std_Dev : Real) return Measured_Result is
      R : Measured_Result := (Outcome with Item => (Value => Value, Std_Dev => Std_Dev));
   begin
      if not Is_Finite (Std_Dev) or else Std_Dev < 0.0 then
         Fail (R, Bad_Std_Dev, "std_dev");
      end if;
      return R;
   end Make;

   procedure Check_Finite (Item : in out Eval; Argument : String) is
   begin
      for O in 1 .. Item.N_Out loop
         if not Is_Finite (Item.Value (O)) then
            Fail (Item, Not_Finite, Argument);
            return;
         end if;
         for I in 1 .. Item.N_In loop
            if not Is_Finite (Item.Gradient (O, I)) then
               Fail (Item, Not_Finite, Argument);
               return;
            end if;
         end loop;
      end loop;
   end Check_Finite;

   --  Name number K of a comma list.
   function Name_Of (Names : String; K : Positive) return String is
      First : Positive := Names'First;
      Count : Positive := 1;
   begin
      for P in Names'Range loop
         if Names (P) = ',' then
            if Count = K then
               return Names (First .. P - 1);
            end if;
            Count := Count + 1;
            First := P + 1;
         end if;
      end loop;
      return (if Count = K then Names (First .. Names'Last) else "");
   end Name_Of;

   --  Refuse a matrix that is not symmetric, has a diagonal other than 1,
   --  or is not positive semidefinite. Gives "" when the matrix is good.
   function Correlation_Fault (R : Matrix; N : Positive) return String is
      Tol : constant Real := 1.0E-12;
      L   : Matrix (1 .. N, 1 .. N) := [others => [others => 0.0]];
      S   : Real;
   begin
      if R'Length (1) /= N or else R'Length (2) /= N then
         return "has the wrong size";
      end if;
      for I in 1 .. N loop
         if abs (R (R'First (1) + I - 1, R'First (2) + I - 1) - 1.0) > Tol then
            return "has a diagonal other than 1";
         end if;
         for J in 1 .. I - 1 loop
            declare
               A : constant Real := R (R'First (1) + I - 1, R'First (2) + J - 1);
               B : constant Real := R (R'First (1) + J - 1, R'First (2) + I - 1);
            begin
               if not Is_Finite (A) or else not Is_Finite (B) or else abs (A - B) > Tol then
                  return "is not symmetric";
               end if;
            end;
         end loop;
      end loop;
      --  Cholesky with a small allowance for a semidefinite matrix.
      for I in 1 .. N loop
         for J in 1 .. I loop
            S := R (R'First (1) + I - 1, R'First (2) + J - 1);
            for K in 1 .. J - 1 loop
               S := S - L (I, K) * L (J, K);
            end loop;
            if I = J then
               if S < -1.0E-9 then
                  return "is not positive semidefinite";
               end if;
               L (I, I) := Sqrt (Real'Max (S, 0.0));
            elsif L (J, J) > 1.0E-12 then
               L (I, J) := S / L (J, J);
            elsif abs S > 1.0E-9 then
               return "is not positive semidefinite";
            end if;
         end loop;
      end loop;
      return "";
   end Correlation_Fault;

   function Propagate
     (Names       : String;
      Evaluate    : Evaluator;
      Index       : Positive;
      Values      : Vector;
      Std_Devs    : Vector;
      Correlation : Matrix := No_Matrix) return Propagated
   is
      N      : constant Natural := Values'Length;
      Result : Propagated (N);
      Has_R  : constant Boolean := Correlation'Length (1) > 0;
      Sum    : Real := 0.0;
   begin
      if Std_Devs'Length /= N then
         Fail (Result, Out_Of_Range, "std_devs");
         return Result;
      end if;
      for I in 1 .. N loop
         declare
            S : constant Real := Std_Devs (Std_Devs'First + I - 1);
         begin
            if not Is_Finite (S) or else S < 0.0 then
               Fail (Result, Bad_Std_Dev, Name_Of (Names, I));
               return Result;
            end if;
         end;
      end loop;
      if Has_R then
         declare
            Fault : constant String := Correlation_Fault (Correlation, N);
         begin
            if Fault /= "" then
               Fail (Result, Bad_Correlation, Fault);
               return Result;
            end if;
         end;
      end if;
      declare
         E : constant Eval := Evaluate (Values);
      begin
         if E.Status /= Ok then
            Result.Status := E.Status;
            Result.Argument := E.Argument;
            Result.Reason := E.Reason;
            return Result;
         end if;
         for I in 1 .. N loop
            Result.Gradient (I) := E.Gradient (Index, I);
         end loop;
         Result.Value := E.Value (Index);
         for I in 1 .. N loop
            for J in 1 .. N loop
               declare
                  Rij : constant Real :=
                    (if I = J then 1.0
                     elsif Has_R
                     then Correlation (Correlation'First (1) + I - 1, Correlation'First (2) + J - 1)
                     else 0.0);
               begin
                  Sum := Sum + E.Gradient (Index, I) * E.Gradient (Index, J)
                    * Std_Devs (Std_Devs'First + I - 1) * Std_Devs (Std_Devs'First + J - 1) * Rij;
               end;
            end loop;
         end loop;
         Result.Std_Dev := Sqrt (Real'Max (Sum, 0.0));
         if not Is_Finite (Result.Std_Dev) then
            Fail (Result, Unavailable, "the standard deviation is not finite");
         end if;
      end;
      return Result;
   end Propagate;

   function Measured_Call
     (Names    : String;
      Evaluate : Evaluator;
      Index    : Positive;
      Inputs   : Measured_Array) return Uncertain_Result
   is
      Values : Vector (1 .. Inputs'Length);
      Sd     : Vector (1 .. Inputs'Length);
      Result : Uncertain_Result;
   begin
      for I in Values'Range loop
         Values (I) := Inputs (Inputs'First + I - 1).Value;
         Sd (I) := Inputs (Inputs'First + I - 1).Std_Dev;
      end loop;
      declare
         P : constant Propagated := Propagate (Names, Evaluate, Index, Values, Sd);
      begin
         Result.Status := P.Status;
         Result.Argument := P.Argument;
         Result.Reason := P.Reason;
         Result.Value := P.Value;
         Result.Std_Dev := P.Std_Dev;
      end;
      return Result;
   end Measured_Call;

end Ricemath_Pressure.Uncertain;
