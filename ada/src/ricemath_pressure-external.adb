with Ada.Numerics.Long_Elementary_Functions; use Ada.Numerics.Long_Elementary_Functions;
with Ricemath_Pressure.Engine; use Ricemath_Pressure.Engine;

package body Ricemath_Pressure.External is

   ---------------------------------------------------------------------------
   --  A number with its derivatives for up to 5 inputs (forward mode)

   subtype Index is Positive range 1 .. 5;

   type Dual is record
      V : Real := 0.0;
      D : Real_Array (Index) := (others => 0.0);
   end record;

   function K (X : Real) return Dual is ((V => X, D => (others => 0.0)));

   function Var (X : Real; I : Index) return Dual is
      R : Dual := (V => X, D => (others => 0.0));
   begin
      R.D (I) := 1.0;
      return R;
   end Var;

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

   function Root (A : Dual) return Dual is
      R : Dual;
      S : constant Real := Sqrt (A.V);
   begin
      R.V := S;
      for I in Index loop
         R.D (I) := A.D (I) * (0.5 / S);
      end loop;
      return R;
   end Root;

   Coefficient : constant Real := Real (242) / Real (100);  --  the printed coefficient
   Offset      : constant Real := Real (45) / Real (100);   --  the printed offset
   Nu_Range    : constant Range_Pair := (Low => -1.0, High => 0.5);

   function Bad (Status : Outcome; N : Natural) return Evaluation is
      Result : Evaluation;
   begin
      Result.Status := Status;
      Result.N := N;
      Result.M := 1;
      return Result;
   end Bad;

   function Ev1 (X : Dual; N : Natural; Argument : String) return Evaluation is
      E : Evaluation;
   begin
      E.N := N;
      E.M := 1;
      E.V (1) := X.V;
      for I in 1 .. N loop
         E.G (1, I) := X.D (I);
      end loop;
      return Finite_Or_Error (E, Argument);
   end Ev1;

   function Check_Shell (E, Nu, T, D : Real) return Outcome is
      Check : Outcome := Need_Positive (E, "e");
   begin
      if Check.Status = Ok and then not (Is_Finite (Nu) and then Nu >= -1.0 and then Nu <= 0.5)
      then
         Check := Failure (Out_Of_Range, "nu");
      end if;
      if Check.Status = Ok then
         Check := Need_Positive (T, "t");
      end if;
      if Check.Status = Ok then
         Check := Need_Positive (D, "d");
      end if;
      if Check.Status = Ok and then T >= D then
         Check := Failure (Out_Of_Range, "t");
      end if;
      return Check;
   end Check_Shell;

   function Long_Dual (E, Nu, X : Dual) return Dual is
     (K (2.0) * E / (K (1.0) - Nu * Nu) * X * X * X);

   function Finite_Coefficient (E, Nu, X : Dual) return Dual is
      S : constant Dual := K (1.0) - Nu * Nu;
   begin
      return K (Coefficient) * E * X * X * Root (X) / (Root (S) * Root (Root (S)));
   end Finite_Coefficient;

   --  Gives Ok = False when the denominator is not above 0 (the "length" argument).
   procedure Finite_Dual
     (E, Nu, X, L_Over_D : Dual; Good : out Boolean; Result : out Dual)
   is
      Den : constant Dual := L_Over_D - K (Offset) * Root (X);
   begin
      Result := K (0.0);
      Good := Den.V > 0.0;
      if Good then
         Result := Finite_Coefficient (E, Nu, X) / Den;
      end if;
   end Finite_Dual;

   function Ev_Long (V : Real_Array) return Evaluation is
   begin
      if V'Length /= 4 then
         return Bad (Failure (Out_Of_Range, "values"), 4);
      end if;
      declare
         Check : constant Outcome := Check_Shell (V (V'First), V (V'First + 1),
                                                  V (V'First + 2), V (V'First + 3));
         X : Dual;
      begin
         if Check.Status /= Ok then
            return Bad (Check, 4);
         end if;
         X := Var (V (V'First + 2), 3) / Var (V (V'First + 3), 4);
         return Ev1 (Long_Dual (Var (V (V'First), 1), Var (V (V'First + 1), 2), X), 4, "t");
      end;
   end Ev_Long;

   function Ev_Finite (V : Real_Array) return Evaluation is
   begin
      if V'Length /= 5 then
         return Bad (Failure (Out_Of_Range, "values"), 5);
      end if;
      declare
         Check : Outcome := Check_Shell (V (V'First), V (V'First + 1),
                                         V (V'First + 2), V (V'First + 3));
         X    : Dual;
         R    : Dual;
         Good : Boolean;
      begin
         if Check.Status = Ok then
            Check := Need_Positive (V (V'First + 4), "length");
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 5);
         end if;
         X := Var (V (V'First + 2), 3) / Var (V (V'First + 3), 4);
         Finite_Dual
           (Var (V (V'First), 1), Var (V (V'First + 1), 2), X,
            Var (V (V'First + 4), 5) / Var (V (V'First + 3), 4), Good, R);
         if not Good then
            return Bad (Failure (Out_Of_Range, "length"), 5);
         end if;
         return Ev1 (R, 5, "length");
      end;
   end Ev_Finite;

   type Strain_Mode is (Auto, Force_Long, Force_Finite);

   function Ev_Strain (V : Real_Array; Mode : Strain_Mode) return Evaluation is
   begin
      if V'Length /= 4 then
         return Bad (Failure (Out_Of_Range, "values"), 4);
      end if;
      declare
         Nu : constant Real := V (V'First);
         D  : constant Real := V (V'First + 1);
         T  : constant Real := V (V'First + 2);
         L  : constant Real := V (V'First + 3);
         Check : Outcome := Check_Shell (1.0, Nu, T, D);
         X, A, B, P : Dual;
         Good : Boolean;
      begin
         if Check.Status = Ok then
            Check := Need_Positive (L, "length");
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 4);
         end if;
         X := Var (T, 3) / Var (D, 2);
         A := Long_Dual (K (1.0), Var (Nu, 1), X);
         Finite_Dual (K (1.0), Var (Nu, 1), X, Var (L, 4) / Var (D, 2), Good, B);
         P := A;
         if Good then
            case Mode is
               when Force_Long => null;
               when Force_Finite => P := B;
               when Auto => if B.V > A.V then P := B; end if;
            end case;
         end if;
         return Ev1 (P * Var (D, 2) / (K (2.0) * Var (T, 3)), 4, "length");
      end;
   end Ev_Strain;

   function Ev_Strain_Auto (V : Real_Array) return Evaluation is (Ev_Strain (V, Auto));
   function Ev_Strain_Long (V : Real_Array) return Evaluation is (Ev_Strain (V, Force_Long));
   function Ev_Strain_Fin (V : Real_Array) return Evaluation is (Ev_Strain (V, Force_Finite));

   ---------------------------------------------------------------------------

   Names4 : constant Name_Array (1 .. 4) :=
     (Name ("e"), Name ("nu"), Name ("t"), Name ("d"));
   Ranges4 : constant Range_Array (1 .. 4) :=
     (Positive_Value, Nu_Range, Positive_Value, Positive_Value);
   Names5 : constant Name_Array (1 .. 5) :=
     (Name ("e"), Name ("nu"), Name ("t"), Name ("d"), Name ("length"));
   Ranges5 : constant Range_Array (1 .. 5) :=
     (Positive_Value, Nu_Range, Positive_Value, Positive_Value, Positive_Value);
   Strain_Names : constant Name_Array (1 .. 4) :=
     (Name ("nu"), Name ("d"), Name ("t"), Name ("length"));
   Strain_Ranges : constant Range_Array (1 .. 4) :=
     (Nu_Range, Positive_Value, Positive_Value, Positive_Value);

   function Plain (Eval : Evaluator; Values : Real_Array) return Real_Result is
      Ev : constant Evaluation := Eval (Values);
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, Value => 0.0);
      end if;
      return (Status => Success, Value => Ev.V (1));
   end Plain;

   function Propagate_Single
     (Eval : Evaluator; Input_Names : Name_Array; Ranges : Range_Array;
      Values, Std_Devs : Real_Array; Correlation : Matrix) return Propagated_Result
   is
      Set    : constant Propagated_Set :=
        Propagate (Input_Names, Ranges, Values, Std_Devs, Correlation, Eval);
      Result : Propagated_Result;
   begin
      Result.Status := Set.Status;
      if Set.Status.Status /= Ok then
         return Result;
      end if;
      if not Set.Outputs (1).Available then
         Result.Status := Failure (Unavailable, Reason => Names.To_String (Set.Outputs (1).Reason));
         return Result;
      end if;
      Result.Output := Set.Outputs (1).Item;
      Result.Count := Values'Length;
      for I in 1 .. Values'Length loop
         Result.Gradient (I) := Set.Gradient (1, I);
      end loop;
      return Result;
   end Propagate_Single;

   function To_U (P : Propagated_Result) return Uncertain_Result is
     ((Status => P.Status, Item => P.Output));

   --  External collapse of a long tube

   function External_Collapse_Long (E, Nu, T, D : Real) return Real_Result is
     (Plain (Ev_Long'Access, (E, Nu, T, D)));

   function External_Collapse_Long_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Long'Access, Names4, Ranges4, Values, Std_Devs, Correlation));

   function External_Collapse_Long_U (E, Nu, T, D : Measured) return Uncertain_Result is
     (To_U (External_Collapse_Long_Propagate
              ((E.Value, Nu.Value, T.Value, D.Value),
               (E.Std_Dev, Nu.Std_Dev, T.Std_Dev, D.Std_Dev))));

   --  External collapse of a tube of finite length

   function External_Collapse_Finite (E, Nu, T, D, Length : Real) return Real_Result is
     (Plain (Ev_Finite'Access, (E, Nu, T, D, Length)));

   function External_Collapse_Finite_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Finite'Access, Names5, Ranges5, Values, Std_Devs, Correlation));

   function External_Collapse_Finite_U (E, Nu, T, D, Length : Measured) return Uncertain_Result is
     (To_U (External_Collapse_Finite_Propagate
              ((E.Value, Nu.Value, T.Value, D.Value, Length.Value),
               (E.Std_Dev, Nu.Std_Dev, T.Std_Dev, D.Std_Dev, Length.Std_Dev))));

   --  The governing mode

   function External_Collapse (E, Nu, T, D, Length : Real) return Collapse_Result is
      A : constant Real_Result := External_Collapse_Long (E, Nu, T, D);
   begin
      if A.Status.Status /= Ok then
         return (Status => A.Status, others => <>);
      end if;
      declare
         Check : constant Outcome := Need_Positive (Length, "length");
      begin
         if Check.Status /= Ok then
            return (Status => Check, others => <>);
         end if;
      end;
      declare
         B : constant Real_Result := External_Collapse_Finite (E, Nu, T, D, Length);
      begin
         if B.Status.Status = Ok then
            if B.Value > A.Value then
               return (Status => Success, Pressure => B.Value, Governing => Finite_Length);
            end if;
            return (Status => Success, Pressure => A.Value, Governing => Long_Tube);
         elsif B.Status.Status = Out_Of_Range
           and then Names.To_String (B.Status.Argument) = "length"
         then
            return (Status => Success, Pressure => A.Value, Governing => Long_Tube);
         end if;
         return (Status => B.Status, others => <>);
      end;
   end External_Collapse;

   --  Strain factor

   function External_Strain_Factor (Nu, D, T, Length : Real) return Real_Result is
     (Plain (Ev_Strain_Auto'Access, (Nu, D, T, Length)));

   function External_Strain_Factor_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result
   is
      Main : constant Propagated_Result :=
        Propagate_Single (Ev_Strain_Auto'Access, Strain_Names, Strain_Ranges, Values, Std_Devs,
                          Correlation);
      Long : constant Propagated_Result :=
        Propagate_Single (Ev_Strain_Long'Access, Strain_Names, Strain_Ranges, Values, Std_Devs,
                          Correlation);
      Fin  : constant Propagated_Result :=
        Propagate_Single (Ev_Strain_Fin'Access, Strain_Names, Strain_Ranges, Values, Std_Devs,
                          Correlation);
   begin
      if Main.Status.Status /= Ok or else Long.Status.Status /= Ok
        or else Fin.Status.Status /= Ok
      then
         return Main;
      end if;
      declare
         Gap   : constant Real := abs (Long.Output.Value - Fin.Output.Value);
         Reach : constant Real := 2.0 * Real'Max (Long.Output.Std_Dev, Fin.Output.Std_Dev);
         Pick  : Propagated_Result := (if Fin.Output.Std_Dev > Long.Output.Std_Dev then Fin else Long);
      begin
         if Gap <= Reach then
            Pick.Output.Value := Main.Output.Value;
            if Pick.Output.Warning = No_Warning then
               Pick.Output.Warning := Near_Limit;
               Pick.Output.Warning_Input := Name ("length");
            end if;
            return Pick;
         end if;
         return Main;
      end;
   end External_Strain_Factor_Propagate;

   function External_Strain_Factor_U (Nu, D, T, Length : Measured) return Uncertain_Result is
     (To_U (External_Strain_Factor_Propagate
              ((Nu.Value, D.Value, T.Value, Length.Value),
               (Nu.Std_Dev, D.Std_Dev, T.Std_Dev, Length.Std_Dev))));

end Ricemath_Pressure.External;
