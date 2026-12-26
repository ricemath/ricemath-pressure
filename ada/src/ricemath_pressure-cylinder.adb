with Ricemath_Pressure.Engine; use Ricemath_Pressure.Engine;

package body Ricemath_Pressure.Cylinder is

   Lame_Names : constant Name_Array (1 .. 5) :=
     (Name ("p_i"), Name ("p_o"), Name ("r_i"), Name ("r_o"), Name ("r"));

   Lame_Ranges : constant Range_Array (1 .. 5) :=
     (Any_Value, Any_Value, Positive_Value, Positive_Value, Positive_Value);

   --  The Lame pair at radius r for the wall a <= r <= b, with m = 2 (cylinder) or 3 (sphere).
   --  Inputs [p_i, p_o, a, b, r]; outputs radial and hoop stress. A thin wall keeps its
   --  digits because b^m - a^m is written as a product.
   function Lame_Pair (M : Positive; V : Real_Array) return Evaluation is
      Result : Evaluation;
      Check  : Outcome;
      Mf     : constant Real := Real (M);
   begin
      Result.N := 5;
      Result.M := 2;
      if V'Length /= 5 then
         Result.Status := Failure (Out_Of_Range, "values");
         return Result;
      end if;
      declare
         Pi : constant Real := V (V'First);
         Po : constant Real := V (V'First + 1);
         A  : constant Real := V (V'First + 2);
         B  : constant Real := V (V'First + 3);
         R  : constant Real := V (V'First + 4);
      begin
         Check := Need_Finite (Pi, "p_i");
         if Check.Status = Ok then
            Check := Need_Finite (Po, "p_o");
         end if;
         if Check.Status = Ok then
            Check := Need_Positive (A, "r_i");
         end if;
         if Check.Status = Ok then
            Check := Need_Positive (B, "r_o");
         end if;
         if Check.Status = Ok and then not (A < B) then
            Check := Failure (Out_Of_Range, "r_o");
         end if;
         if Check.Status = Ok then
            Check := Need_Finite (R, "r");
         end if;
         if Check.Status = Ok and then not (A <= R and then R <= B) then
            Check := Failure (Out_Of_Range, "r");
         end if;
         if Check.Status /= Ok then
            Result.Status := Check;
            return Result;
         end if;

         declare
            Am  : constant Real := A ** M;
            Bm  : constant Real := B ** M;
            D   : constant Real :=
              (if M = 2 then (B - A) * (B + A) else (B - A) * (B * B + A * B + A * A));
            K   : constant Real := ((A / R) ** M) * Bm;
            N0  : constant Real := Pi * Am - Po * Bm;
            Dp  : constant Real := Pi - Po;
            Am1 : constant Real := A ** (M - 1);
            Bm1 : constant Real := B ** (M - 1);
            Dn0 : constant Real_Array (1 .. 5) := (Am, -Bm, Mf * Pi * Am1, -Mf * Po * Bm1, 0.0);
            Ddp : constant Real_Array (1 .. 5) := (1.0, -1.0, 0.0, 0.0, 0.0);
            Dk  : constant Real_Array (1 .. 5) := (0.0, 0.0, Mf * K / A, Mf * K / B, -Mf * K / R);
            Dd  : constant Real_Array (1 .. 5) := (0.0, 0.0, -Mf * Am1, Mf * Bm1, 0.0);
            --  The hoop weight is 1 for the cylinder and 1/2 for the sphere (exact fraction).
            W   : constant Real_Array (1 .. 2) :=
              (-1.0, (if M = 2 then 1.0 else 1.0 / 2.0));
            S   : Real;
         begin
            for O in 1 .. 2 loop
               S := (N0 + W (O) * Dp * K) / D;
               Result.V (O) := S;
               for I in 1 .. 5 loop
                  Result.G (O, I) :=
                    (Dn0 (I) + W (O) * (Ddp (I) * K + Dp * Dk (I))) / D - S * Dd (I) / D;
               end loop;
            end loop;
         end;
      end;
      return Finite_Or_Error (Result, "r");
   end Lame_Pair;

   --  One output of the pair, as an evaluation with one output.
   function Pick (Pair : Evaluation; Output : Positive) return Evaluation is
      Result : Evaluation;
   begin
      Result.Status := Pair.Status;
      Result.N := Pair.N;
      Result.M := 1;
      if Pair.Status.Status = Ok then
         Result.V (1) := Pair.V (Output);
         for I in 1 .. Pair.N loop
            Result.G (1, I) := Pair.G (Output, I);
         end loop;
      end if;
      return Result;
   end Pick;

   function Ev_Radial (Values : Real_Array) return Evaluation is
     (Pick (Lame_Pair (2, Values), 1));

   function Ev_Hoop (Values : Real_Array) return Evaluation is
     (Pick (Lame_Pair (2, Values), 2));

   function Ev_Sphere (Values : Real_Array) return Evaluation is (Lame_Pair (3, Values));

   ---------------------------------------------------------------------------
   --  Forms shared by the functions with one output

   function Plain (Eval : Evaluator; Values : Real_Array) return Real_Result is
      Ev : constant Evaluation := Eval (Values);
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, Value => 0.0);
      end if;
      return (Status => Success, Value => Ev.V (1));
   end Plain;

   function Propagate_Named
     (Eval : Evaluator; Input_Names : Name_Array; Ranges : Range_Array;
      Values, Std_Devs : Real_Array; Correlation : Matrix)
      return Propagated_Result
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

   function Propagate_Single
     (Eval : Evaluator; Values, Std_Devs : Real_Array; Correlation : Matrix)
      return Propagated_Result is
     (Propagate_Named (Eval, Lame_Names, Lame_Ranges, Values, Std_Devs, Correlation));

   function Values_Of (P_I, P_O, R_I, R_O, R : Measured) return Real_Array is
     ((P_I.Value, P_O.Value, R_I.Value, R_O.Value, R.Value));

   function Std_Devs_Of (P_I, P_O, R_I, R_O, R : Measured) return Real_Array is
     ((P_I.Std_Dev, P_O.Std_Dev, R_I.Std_Dev, R_O.Std_Dev, R.Std_Dev));

   function Single_U
     (Eval : Evaluator; P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result
   is
      P : constant Propagated_Result :=
        Propagate_Single
          (Eval, Values_Of (P_I, P_O, R_I, R_O, R), Std_Devs_Of (P_I, P_O, R_I, R_O, R),
           No_Correlation);
   begin
      return (Status => P.Status, Item => P.Output);
   end Single_U;

   ---------------------------------------------------------------------------
   --  Lame radial stress

   function Lame_Radial_Stress (P_I, P_O, R_I, R_O, R : Real) return Real_Result is
     (Plain (Ev_Radial'Access, (P_I, P_O, R_I, R_O, R)));

   function Lame_Radial_Stress_U (P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result is
     (Single_U (Ev_Radial'Access, P_I, P_O, R_I, R_O, R));

   function Lame_Radial_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Radial'Access, Values, Std_Devs, Correlation));

   ---------------------------------------------------------------------------
   --  Lame hoop stress

   function Lame_Hoop_Stress (P_I, P_O, R_I, R_O, R : Real) return Real_Result is
     (Plain (Ev_Hoop'Access, (P_I, P_O, R_I, R_O, R)));

   function Lame_Hoop_Stress_U (P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result is
     (Single_U (Ev_Hoop'Access, P_I, P_O, R_I, R_O, R));

   function Lame_Hoop_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Hoop'Access, Values, Std_Devs, Correlation));

   ---------------------------------------------------------------------------
   --  Thick sphere

   function Thick_Sphere_Stresses (P_I, P_O, R_I, R_O, R : Real) return Sphere_Result is
      Ev : constant Evaluation := Ev_Sphere ((P_I, P_O, R_I, R_O, R));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Radial => Ev.V (1), Hoop => Ev.V (2));
   end Thick_Sphere_Stresses;

   function Thick_Sphere_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (Lame_Names, Lame_Ranges, Values, Std_Devs, Correlation, Ev_Sphere'Access));

   function Thick_Sphere_Stresses_U (P_I, P_O, R_I, R_O, R : Measured) return Propagated_Set is
     (Thick_Sphere_Stresses_Propagate
        (Values_Of (P_I, P_O, R_I, R_O, R), Std_Devs_Of (P_I, P_O, R_I, R_O, R), No_Correlation));

   --  @@GENERATED_MARK@@
end Ricemath_Pressure.Cylinder;
