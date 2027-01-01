with Ada.Numerics.Long_Elementary_Functions;

package body Ricemath_Pressure.Engine is

   use Ada.Numerics.Long_Elementary_Functions;

   --  Tolerance of the correlation check (spec/uncertainty.md section 3).
   Corr_Tol : constant Real := 1.0e-9;

   function Name (Text : String) return Names.Bounded_String is
     (Names.To_Bounded_String (Text, Ada.Strings.Right));

   function Need_Finite (X : Real; Argument : String) return Outcome is
   begin
      if Is_Finite (X) then
         return Success;
      end if;
      return Failure (Out_Of_Range, Argument);
   end Need_Finite;

   function Need_Positive (X : Real; Argument : String) return Outcome is
   begin
      if Is_Finite (X) and then X > 0.0 then
         return Success;
      end if;
      return Failure (Out_Of_Range, Argument);
   end Need_Positive;

   function Finite_Or_Error (Item : Evaluation; Argument : String) return Evaluation is
      Result : Evaluation := Item;
   begin
      for K in 1 .. Item.M loop
         if not Is_Finite (Item.V (K)) then
            Result.Status := Failure (Not_Finite, Argument);
            return Result;
         end if;
         for I in 1 .. Item.N loop
            if not Is_Finite (Item.G (K, I)) then
               Result.Status := Failure (Not_Finite, Argument);
               return Result;
            end if;
         end loop;
      end loop;
      return Result;
   end Finite_Or_Error;

   --  Cholesky with a tolerance: a semidefinite matrix passes.
   function Check_Correlation (C : Matrix; N : Positive) return Outcome is
      L : Matrix (1 .. N, 1 .. N) := (others => (others => 0.0));
      S, D, T : Real;
   begin
      if C'Length (1) /= N or else C'Length (2) /= N
        or else C'First (1) /= 1 or else C'First (2) /= 1
      then
         return Failure (Bad_Correlation, Reason => "does not have one row and column for each input");
      end if;
      for I in 1 .. N loop
         if abs (C (I, I) - 1.0) > Corr_Tol then
            return Failure (Bad_Correlation, Reason => "has a diagonal other than 1");
         end if;
         for J in 1 .. I - 1 loop
            if abs (C (I, J) - C (J, I)) > Corr_Tol then
               return Failure (Bad_Correlation, Reason => "is not symmetric");
            end if;
         end loop;
      end loop;
      for J in 1 .. N loop
         S := C (J, J);
         for K in 1 .. J - 1 loop
            S := S - L (J, K) * L (J, K);
         end loop;
         if S < -Corr_Tol then
            return Failure (Bad_Correlation, Reason => "is not positive semidefinite");
         end if;
         D := Sqrt (Real'Max (S, 0.0));
         for I in J + 1 .. N loop
            T := C (I, J);
            for K in 1 .. J - 1 loop
               T := T - L (I, K) * L (J, K);
            end loop;
            if D > Corr_Tol then
               L (I, J) := T / D;
            elsif abs T > Corr_Tol then
               return Failure (Bad_Correlation, Reason => "is not positive semidefinite");
            end if;
         end loop;
         L (J, J) := D;
      end loop;
      return Success;
   end Check_Correlation;

   pragma Annotate (Gnatcheck, Exempt_On, "Metrics_Cyclomatic_Complexity",
                    "one propagation loop over all input forms; a split would hide its form");
   function Propagate
     (Input_Names : Name_Array;
      Ranges      : Range_Array;
      Values      : Real_Array;
      Std_Devs    : Real_Array;
      Correlation : Matrix;
      Eval        : Evaluator) return Propagated_Set
   is
      N      : constant Natural := Values'Length;
      Result : Propagated_Set;
      Check  : Outcome;
   begin
      if N = 0 or else N > Max_Inputs or else Values'First /= 1
        or else Input_Names'Length /= N or else Ranges'Length /= N
      then
         Result.Status := Failure (Out_Of_Range, "values");
         return Result;
      end if;
      if Std_Devs'First /= 1 or else Std_Devs'Length /= N then
         Result.Status := Failure (Out_Of_Range, "std_devs");
         return Result;
      end if;
      for I in 1 .. N loop
         if not (Is_Finite (Std_Devs (I)) and then Std_Devs (I) >= 0.0) then
            Result.Status := Failure (Bad_Std_Dev, Names.To_String (Input_Names (I)));
            return Result;
         end if;
      end loop;
      if Correlation'Length (1) /= 0 or else Correlation'Length (2) /= 0 then
         Check := Check_Correlation (Correlation, N);
         if Check.Status /= Ok then
            Result.Status := Check;
            return Result;
         end if;
      end if;

      declare
         Ev      : constant Evaluation := Eval (Values);
         Warning : Warning_Kind := No_Warning;
         Warn_In : Names.Bounded_String := Names.Null_Bounded_String;
         Any_Sd  : Boolean := False;
         W       : Real_Array (1 .. N);
         Var, R  : Real;
         Scale, Scaled : Real;
         Sd      : Real;
         Sd_Finite : Boolean;
      begin
         if Ev.Status.Status /= Ok then
            Result.Status := Ev.Status;
            return Result;
         end if;
         for I in 1 .. N loop
            if Std_Devs (I) > 0.0 then
               Any_Sd := True;
               if Warning = No_Warning
                 and then (Values (I) - 2.0 * Std_Devs (I) < Ranges (Ranges'First + I - 1).Low
                           or else Values (I) + 2.0 * Std_Devs (I) > Ranges (Ranges'First + I - 1).High)
               then
                  Warning := Near_Limit;
                  Warn_In := Input_Names (I);
               end if;
            end if;
         end loop;

         for K in 1 .. Ev.M loop
            Sd_Finite := True;
            for I in 1 .. N loop
               Result.Gradient (K, I) := Ev.G (K, I);
            end loop;
            if Ev.Not_Available (K) then
               if Any_Sd then
                  Result.Outputs (K) :=
                    (Available => False, Reason => Ev.Unavail_Reason (K), Item => (others => <>));
               else
                  Result.Outputs (K) :=
                    (Available => True, Reason => Names.Null_Bounded_String,
                     Item => (Value => Ev.V (K), Std_Dev => 0.0,
                              Warning => Warning, Warning_Input => Warn_In));
               end if;
            else
               for I in 1 .. N loop
                  W (I) := Ev.G (K, I) * Std_Devs (I);
               end loop;
               Var := 0.0;
               for I in 1 .. N loop
                  for J in 1 .. N loop
                     if Correlation'Length (1) /= 0 then
                        R := Correlation (I, J);
                     elsif I = J then
                        R := 1.0;
                     else
                        R := 0.0;
                     end if;
                     if W (I) /= 0.0 and then W (J) /= 0.0 and then R /= 0.0 then
                        Var := Var + W (I) * W (J) * R;
                     end if;
                  end loop;
               end loop;
               if Is_Finite (Var) then
                  Sd := Sqrt (Real'Max (Var, 0.0));
               else
                  Scale := 0.0;
                  for I in 1 .. N loop
                     Scale := Real'Max (Scale, abs W (I));
                  end loop;
                  if not Is_Finite (Scale) then
                     Sd := Real'Last;
                     Sd_Finite := False;
                  else
                     Scaled := 0.0;
                     for I in 1 .. N loop
                        for J in 1 .. N loop
                           if Correlation'Length (1) /= 0 then
                              R := Correlation (I, J);
                           elsif I = J then
                              R := 1.0;
                           else
                              R := 0.0;
                           end if;
                           if W (I) /= 0.0 and then W (J) /= 0.0 and then R /= 0.0 then
                              Scaled := Scaled + (W (I) / Scale) * (W (J) / Scale) * R;
                           end if;
                        end loop;
                     end loop;
                     Sd := Scale * Sqrt (Real'Max (Scaled, 0.0));
                  end if;
               end if;
               if Sd_Finite and then Is_Finite (Sd) then
                  Result.Outputs (K) :=
                    (Available => True, Reason => Names.Null_Bounded_String,
                     Item => (Value => Ev.V (K), Std_Dev => Sd,
                              Warning => Warning, Warning_Input => Warn_In));
               else
                  Result.Outputs (K) :=
                    (Available => False,
                     Reason => Name ("the standard deviation is not finite"),
                     Item => (others => <>));
               end if;
            end if;
         end loop;
      end;
      return Result;
   end Propagate;
   pragma Annotate (Gnatcheck, Exempt_Off, "Metrics_Cyclomatic_Complexity");

end Ricemath_Pressure.Engine;
