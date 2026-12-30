with Ada.Numerics.Long_Elementary_Functions; use Ada.Numerics.Long_Elementary_Functions;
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
   end Propagate_Named;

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

   ---------------------------------------------------------------------------
   --  Shared helpers of the other functions (ported from src/cylinder.rs)

   --  A variable that the compiler cannot fold: Inf is the infinite safety factor.
   Zero : Real := 0.0;
   pragma Volatile (Zero);
   pragma Warnings (Off, Zero);
   function Inf return Real is (1.0 / Zero);

   Nu_Range : constant Range_Pair := (Low => -1.0, High => 0.5);

   function Bad (Status : Outcome; N, M : Natural) return Evaluation is
      Result : Evaluation;
   begin
      Result.Status := Status;
      Result.N := N;
      Result.M := M;
      return Result;
   end Bad;

   function Need_Nu (X : Real) return Outcome is
     (if Is_Finite (X) and then X >= -1.0 and then X <= 0.5 then Success
      else Failure (Out_Of_Range, "nu"));

   function Need_Radii (A, B : Real) return Outcome is
      Check : Outcome := Need_Positive (A, "r_i");
   begin
      if Check.Status = Ok then
         Check := Need_Positive (B, "r_o");
      end if;
      if Check.Status = Ok and then not (A < B) then
         Check := Failure (Out_Of_Range, "r_o");
      end if;
      return Check;
   end Need_Radii;

   --  The axial stress and its gradient over [p_i, p_o, r_i, r_o, nu].
   procedure Axial
     (Ends : End_Condition; V : Real_Array; Check : out Outcome; S : out Real;
      G : out Real_Array)
   is
      Pi : constant Real := V (V'First);
      Po : constant Real := V (V'First + 1);
      A  : constant Real := V (V'First + 2);
      B  : constant Real := V (V'First + 3);
      Nu : constant Real := V (V'First + 4);
      D  : Real;
      Aa : Real;
      Da : Real_Array (1 .. 5);
   begin
      S := 0.0;
      G := (1 .. 5 => 0.0);
      Check := Need_Finite (Pi, "p_i");
      if Check.Status = Ok then
         Check := Need_Finite (Po, "p_o");
      end if;
      if Check.Status = Ok then
         Check := Need_Radii (A, B);
      end if;
      if Check.Status = Ok then
         Check := Need_Nu (Nu);
      end if;
      if Check.Status /= Ok then
         return;
      end if;
      D := (B - A) * (B + A);
      Aa := (Pi * A * A - Po * B * B) / D;
      Da := (A * A / D, -B * B / D, (2.0 * Pi * A + 2.0 * A * Aa) / D,
             (-2.0 * Po * B - 2.0 * B * Aa) / D, 0.0);
      case Ends is
         when Open =>
            null;
         when Closed =>
            S := Aa;
            G := Da;
         when Plane_Strain =>
            for I in 1 .. 4 loop
               G (I) := 2.0 * Nu * Da (I);
            end loop;
            G (5) := 2.0 * Aa;
            S := Nu * (2.0 * Aa);
      end case;
   end Axial;

   function Run_U
     (Eval : Evaluator; Input_Names : Name_Array; Ranges : Range_Array;
      Values, Std_Devs : Real_Array) return Uncertain_Result
   is
      P : constant Propagated_Result :=
        Propagate_Named (Eval, Input_Names, Ranges, Values, Std_Devs, No_Correlation);
   begin
      return (Status => P.Status, Item => P.Output);
   end Run_U;

   ---------------------------------------------------------------------------
   --  Axial stress

   function Ev_Axial (V : Real_Array; Ends : End_Condition) return Evaluation is
      Check : Outcome;
      S     : Real;
      G     : Real_Array (1 .. 5);
      E     : Evaluation;
   begin
      if V'Length /= 5 then
         return Bad (Failure (Out_Of_Range, "values"), 5, 1);
      end if;
      Axial (Ends, V, Check, S, G);
      if Check.Status /= Ok then
         return Bad (Check, 5, 1);
      end if;
      E.N := 5;
      E.M := 1;
      E.V (1) := S;
      for I in 1 .. 5 loop
         E.G (1, I) := G (I);
      end loop;
      return Finite_Or_Error (E, "p_i");
   end Ev_Axial;

   function Ev_Axial_Open (V : Real_Array) return Evaluation is (Ev_Axial (V, Open));
   function Ev_Axial_Closed (V : Real_Array) return Evaluation is (Ev_Axial (V, Closed));
   function Ev_Axial_Plane (V : Real_Array) return Evaluation is (Ev_Axial (V, Plane_Strain));

   function Axial_Eval (Ends : End_Condition) return Evaluator is
     (case Ends is
         when Open => Ev_Axial_Open'Access,
         when Closed => Ev_Axial_Closed'Access,
         when Plane_Strain => Ev_Axial_Plane'Access);

   Axial_Names : constant Name_Array (1 .. 5) :=
     (Name ("p_i"), Name ("p_o"), Name ("r_i"), Name ("r_o"), Name ("nu"));
   Axial_Ranges : constant Range_Array (1 .. 5) :=
     (Any_Value, Any_Value, Positive_Value, Positive_Value, Nu_Range);

   function Thick_Cylinder_Axial_Stress
     (P_I, P_O, R_I, R_O, Nu : Real; Ends : End_Condition) return Real_Result is
     (Plain (Axial_Eval (Ends), (P_I, P_O, R_I, R_O, Nu)));

   function Thick_Cylinder_Axial_Stress_U
     (P_I, P_O, R_I, R_O, Nu : Measured; Ends : End_Condition) return Uncertain_Result is
     (Run_U (Axial_Eval (Ends), Axial_Names, Axial_Ranges,
             (P_I.Value, P_O.Value, R_I.Value, R_O.Value, Nu.Value),
             (P_I.Std_Dev, P_O.Std_Dev, R_I.Std_Dev, R_O.Std_Dev, Nu.Std_Dev)));

   function Thick_Cylinder_Axial_Stress_Propagate
     (Values, Std_Devs : Real_Array; Ends : End_Condition;
      Correlation : Matrix := No_Correlation) return Propagated_Result is
     (Propagate_Named (Axial_Eval (Ends), Axial_Names, Axial_Ranges, Values, Std_Devs,
                       Correlation));

   ---------------------------------------------------------------------------
   --  Radial displacement

   function Ev_Disp (V : Real_Array; Ends : End_Condition) return Evaluation is
      E     : Evaluation;
      Check : Outcome;
      Sz    : Real;
      Dsz   : Real_Array (1 .. 5);
   begin
      if V'Length /= 7 then
         return Bad (Failure (Out_Of_Range, "values"), 7, 1);
      end if;
      declare
         Pi : constant Real := V (V'First);
         Po : constant Real := V (V'First + 1);
         A  : constant Real := V (V'First + 2);
         B  : constant Real := V (V'First + 3);
         R  : constant Real := V (V'First + 4);
         Em : constant Real := V (V'First + 5);
         Nu : constant Real := V (V'First + 6);
      begin
         Check := Need_Positive (Em, "E");
         if Check.Status /= Ok then
            return Bad (Check, 7, 1);
         end if;
         declare
            Pair : constant Evaluation := Lame_Pair (2, (Pi, Po, A, B, R));
         begin
            if Pair.Status.Status /= Ok then
               return Bad (Pair.Status, 7, 1);
            end if;
            Axial (Ends, (Pi, Po, A, B, Nu), Check, Sz, Dsz);
            if Check.Status /= Ok then
               return Bad (Check, 7, 1);
            end if;
            declare
               Sr : constant Real := Pair.V (1);
               St : constant Real := Pair.V (2);
               Q  : constant Real := St - Nu * (Sr + Sz);
               Dq : Real;
            begin
               E.N := 7;
               E.M := 1;
               E.V (1) := R * Q / Em;
               for I in 1 .. 4 loop
                  Dq := Pair.G (2, I) - Nu * (Pair.G (1, I) + Dsz (I));
                  E.G (1, I) := R * Dq / Em;
               end loop;
               Dq := Pair.G (2, 5) - Nu * Pair.G (1, 5);
               E.G (1, 5) := (Q + R * Dq) / Em;
               E.G (1, 6) := -E.V (1) / Em;
               E.G (1, 7) := R * (-(Sr + Sz) - Nu * Dsz (5)) / Em;
            end;
         end;
      end;
      return Finite_Or_Error (E, "r");
   end Ev_Disp;

   function Ev_Disp_Open (V : Real_Array) return Evaluation is (Ev_Disp (V, Open));
   function Ev_Disp_Closed (V : Real_Array) return Evaluation is (Ev_Disp (V, Closed));
   function Ev_Disp_Plane (V : Real_Array) return Evaluation is (Ev_Disp (V, Plane_Strain));

   function Disp_Eval (Ends : End_Condition) return Evaluator is
     (case Ends is
         when Open => Ev_Disp_Open'Access,
         when Closed => Ev_Disp_Closed'Access,
         when Plane_Strain => Ev_Disp_Plane'Access);

   Disp_Names : constant Name_Array (1 .. 7) :=
     (Name ("p_i"), Name ("p_o"), Name ("r_i"), Name ("r_o"), Name ("r"), Name ("E"),
      Name ("nu"));
   Disp_Ranges : constant Range_Array (1 .. 7) :=
     (Any_Value, Any_Value, Positive_Value, Positive_Value, Positive_Value, Positive_Value,
      Nu_Range);

   function Lame_Radial_Displacement
     (P_I, P_O, R_I, R_O, R, E_Modulus, Nu : Real; Ends : End_Condition) return Real_Result is
     (Plain (Disp_Eval (Ends), (P_I, P_O, R_I, R_O, R, E_Modulus, Nu)));

   function Lame_Radial_Displacement_U
     (P_I, P_O, R_I, R_O, R, E_Modulus, Nu : Measured; Ends : End_Condition)
      return Uncertain_Result is
     (Run_U (Disp_Eval (Ends), Disp_Names, Disp_Ranges,
             (P_I.Value, P_O.Value, R_I.Value, R_O.Value, R.Value, E_Modulus.Value, Nu.Value),
             (P_I.Std_Dev, P_O.Std_Dev, R_I.Std_Dev, R_O.Std_Dev, R.Std_Dev,
              E_Modulus.Std_Dev, Nu.Std_Dev)));

   function Lame_Radial_Displacement_Propagate
     (Values, Std_Devs : Real_Array; Ends : End_Condition;
      Correlation : Matrix := No_Correlation) return Propagated_Result is
     (Propagate_Named (Disp_Eval (Ends), Disp_Names, Disp_Ranges, Values, Std_Devs,
                       Correlation));

   ---------------------------------------------------------------------------
   --  Required thickness of a thin wall

   function Ev_Thickness (V : Real_Array; Wall : Shape) return Evaluation is
      E : Evaluation;
   begin
      if V'Length /= 4 then
         return Bad (Failure (Out_Of_Range, "values"), 4, 1);
      end if;
      declare
         P   : constant Real := V (V'First);
         R   : constant Real := V (V'First + 1);
         S   : constant Real := V (V'First + 2);
         Eff : constant Real := V (V'First + 3);
         C   : constant Real := (if Wall = Tube then 1.0 else 1.0 / 2.0);
         T   : Real;
         Check : Outcome;
      begin
         if not (Is_Finite (P) and then P >= 0.0) then
            return Bad (Failure (Out_Of_Range, "p"), 4, 1);
         end if;
         Check := Need_Positive (R, "r");
         if Check.Status = Ok then
            Check := Need_Positive (S, "sigma_allow");
         end if;
         if Check.Status = Ok
           and then not (Is_Finite (Eff) and then Eff > 0.0 and then Eff <= 1.0)
         then
            Check := Failure (Out_Of_Range, "joint_efficiency");
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 4, 1);
         end if;
         T := C * P * R / (Eff * S);
         E.N := 4;
         E.M := 1;
         E.V (1) := T;
         E.G (1, 1) := C * R / (Eff * S);
         E.G (1, 2) := C * P / (Eff * S);
         E.G (1, 3) := -T / S;
         E.G (1, 4) := -T / Eff;
      end;
      return Finite_Or_Error (E, "p");
   end Ev_Thickness;

   function Ev_Thick_Cyl (V : Real_Array) return Evaluation is (Ev_Thickness (V, Tube));
   function Ev_Thick_Sph (V : Real_Array) return Evaluation is (Ev_Thickness (V, Sphere));

   function Thick_Eval (Wall : Shape) return Evaluator is
     (if Wall = Tube then Ev_Thick_Cyl'Access else Ev_Thick_Sph'Access);

   Thick_Names : constant Name_Array (1 .. 4) :=
     (Name ("p"), Name ("r"), Name ("sigma_allow"), Name ("joint_efficiency"));
   Thick_Ranges : constant Range_Array (1 .. 4) :=
     (Positive_Value, Positive_Value, Positive_Value, (Low => 0.0, High => 1.0));

   function Thin_Wall_Required_Thickness
     (P, R, Sigma_Allow, Joint_Efficiency : Real; Wall : Shape) return Real_Result is
     (Plain (Thick_Eval (Wall), (P, R, Sigma_Allow, Joint_Efficiency)));

   function Thin_Wall_Required_Thickness_U
     (P, R, Sigma_Allow, Joint_Efficiency : Measured; Wall : Shape) return Uncertain_Result is
     (Run_U (Thick_Eval (Wall), Thick_Names, Thick_Ranges,
             (P.Value, R.Value, Sigma_Allow.Value, Joint_Efficiency.Value),
             (P.Std_Dev, R.Std_Dev, Sigma_Allow.Std_Dev, Joint_Efficiency.Std_Dev)));

   function Thin_Wall_Required_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Wall : Shape;
      Correlation : Matrix := No_Correlation) return Propagated_Result is
     (Propagate_Named (Thick_Eval (Wall), Thick_Names, Thick_Ranges, Values, Std_Devs,
                       Correlation));

   ---------------------------------------------------------------------------
   --  Shrink fit

   --  The contact pressure and its gradient for [delta, r_i, r_c, r_o, E_i, nu_i, E_o, nu_o].
   procedure Fit_Pressure
     (V : Real_Array; Check : out Outcome; P : out Real; G : out Real_Array)
   is
      Interference : constant Real := V (V'First);
      Ri    : constant Real := V (V'First + 1);
      Rc    : constant Real := V (V'First + 2);
      Ro    : constant Real := V (V'First + 3);
      Ei    : constant Real := V (V'First + 4);
      Nui   : constant Real := V (V'First + 5);
      Eo    : constant Real := V (V'First + 6);
      Nuo   : constant Real := V (V'First + 7);
   begin
      P := 0.0;
      G := (1 .. 8 => 0.0);
      if not (Is_Finite (Interference) and then Interference >= 0.0) then
         Check := Failure (Out_Of_Range, "delta");
         return;
      end if;
      Check := Need_Positive (Ri, "r_i");
      if Check.Status = Ok then
         Check := Need_Positive (Rc, "r_c");
      end if;
      if Check.Status = Ok then
         Check := Need_Positive (Ro, "r_o");
      end if;
      if Check.Status = Ok and then not (Ri < Rc and then Rc < Ro) then
         Check := Failure (Out_Of_Range, "r_c");
      end if;
      if Check.Status = Ok then
         Check := Need_Positive (Ei, "E_inner");
      end if;
      if Check.Status = Ok then
         Check := Need_Positive (Eo, "E_outer");
      end if;
      if Check.Status = Ok and then Need_Nu (Nui).Status /= Ok then
         Check := Failure (Out_Of_Range, "nu");
      end if;
      if Check.Status = Ok and then Need_Nu (Nuo).Status /= Ok then
         Check := Failure (Out_Of_Range, "nu");
      end if;
      if Check.Status /= Ok then
         return;
      end if;
      declare
         Do2 : constant Real := (Ro - Rc) * (Ro + Rc);
         Di2 : constant Real := (Rc - Ri) * (Rc + Ri);
         Fo  : constant Real := (Ro * Ro + Rc * Rc) / Do2;
         Fi  : constant Real := (Rc * Rc + Ri * Ri) / Di2;
         Go  : constant Real := (Fo + Nuo) / Eo;
         Gi  : constant Real := (Fi - Nui) / Ei;
         F   : constant Real := Rc * (Go + Gi);
         Pp  : constant Real := Interference / F;
         Dfo_Ro : constant Real := -4.0 * Ro * Rc * Rc / (Do2 * Do2);
         Dfo_Rc : constant Real := 4.0 * Rc * Ro * Ro / (Do2 * Do2);
         Dfi_Rc : constant Real := -4.0 * Rc * Ri * Ri / (Di2 * Di2);
         Dfi_Ri : constant Real := 4.0 * Ri * Rc * Rc / (Di2 * Di2);
         Df  : constant Real_Array (1 .. 8) :=
           (0.0, Rc * Dfi_Ri / Ei, (Go + Gi) + Rc * (Dfo_Rc / Eo + Dfi_Rc / Ei),
            Rc * Dfo_Ro / Eo, -Rc * Gi / Ei, -Rc / Ei, -Rc * Go / Eo, Rc / Eo);
         Ok_Finite : Boolean := Is_Finite (Pp);
      begin
         P := Pp;
         for I in 1 .. 8 loop
            G (I) := -Pp * Df (I) / F;
         end loop;
         G (1) := 1.0 / F;
         for I in 1 .. 8 loop
            Ok_Finite := Ok_Finite and then Is_Finite (G (I));
         end loop;
         if not Ok_Finite then
            Check := Failure (Not_Finite, "delta");
         end if;
      end;
   end Fit_Pressure;

   function Ev_Fit (V : Real_Array) return Evaluation is
      E     : Evaluation;
      Check : Outcome;
      P     : Real;
      G     : Real_Array (1 .. 8);
   begin
      if V'Length /= 8 then
         return Bad (Failure (Out_Of_Range, "values"), 8, 1);
      end if;
      Fit_Pressure (V, Check, P, G);
      if Check.Status /= Ok then
         return Bad (Check, 8, 1);
      end if;
      E.N := 8;
      E.M := 1;
      E.V (1) := P;
      for I in 1 .. 8 loop
         E.G (1, I) := G (I);
      end loop;
      return E;
   end Ev_Fit;

   Fit_Names : constant Name_Array (1 .. 8) :=
     (Name ("delta"), Name ("r_i"), Name ("r_c"), Name ("r_o"), Name ("E_inner"),
      Name ("nu_inner"), Name ("E_outer"), Name ("nu_outer"));
   Fit_Ranges : constant Range_Array (1 .. 8) :=
     (Positive_Value, Positive_Value, Positive_Value, Positive_Value, Positive_Value, Nu_Range,
      Positive_Value, Nu_Range);

   function Compound_Cylinder_Interface_Pressure
     (Interference, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer : Real) return Real_Result is
     (Plain (Ev_Fit'Access, (Interference, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer)));

   function Compound_Cylinder_Interface_Pressure_U
     (Interference, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer : Measured)
      return Uncertain_Result is
     (Run_U (Ev_Fit'Access, Fit_Names, Fit_Ranges,
             (Interference.Value, R_I.Value, R_C.Value, R_O.Value, E_Inner.Value, Nu_Inner.Value,
              E_Outer.Value, Nu_Outer.Value),
             (Interference.Std_Dev, R_I.Std_Dev, R_C.Std_Dev, R_O.Std_Dev, E_Inner.Std_Dev,
              Nu_Inner.Std_Dev, E_Outer.Std_Dev, Nu_Outer.Std_Dev)));

   function Compound_Cylinder_Interface_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Named (Ev_Fit'Access, Fit_Names, Fit_Ranges, Values, Std_Devs, Correlation));

   ---------------------------------------------------------------------------
   --  Membrane stresses

   function Ev_Membrane (V : Real_Array; Wall : Shape; Ends : End_Condition) return Evaluation is
      E     : Evaluation;
      Check : Outcome;
   begin
      if V'Length /= 3 then
         return Bad (Failure (Out_Of_Range, "values"), 3, 3);
      end if;
      declare
         P : constant Real := V (V'First);
         R : constant Real := V (V'First + 1);
         T : constant Real := V (V'First + 2);
         Ch, Ca : Real;
      begin
         Check := Need_Finite (P, "p");
         if Check.Status = Ok then
            Check := Need_Positive (R, "r");
         end if;
         if Check.Status = Ok then
            Check := Need_Positive (T, "t");
         end if;
         if Check.Status = Ok and then Wall = Tube and then Ends = Plane_Strain then
            Check := Failure (Out_Of_Range, "ends");
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 3, 3);
         end if;
         if Wall = Sphere then
            Ch := 1.0 / 2.0;
            Ca := 1.0 / 2.0;
         elsif Ends = Open then
            Ch := 1.0;
            Ca := 0.0;
         else
            Ch := 1.0;
            Ca := 1.0 / 2.0;
         end if;
         E.N := 3;
         E.M := 3;
         for K in 1 .. 2 loop
            declare
               C : constant Real := (if K = 1 then Ch else Ca);
            begin
               E.V (K) := C * P * R / T;
               E.G (K, 1) := C * R / T;
               E.G (K, 2) := C * P / T;
               E.G (K, 3) := -C * P * R / (T * T);
            end;
         end loop;
         E.V (3) := -P / 2.0;
         E.G (3, 1) := -0.5;
      end;
      return Finite_Or_Error (E, "p");
   end Ev_Membrane;

   function Ev_Mem_Cyl_Open (V : Real_Array) return Evaluation is
     (Ev_Membrane (V, Tube, Open));
   function Ev_Mem_Cyl_Closed (V : Real_Array) return Evaluation is
     (Ev_Membrane (V, Tube, Closed));
   function Ev_Mem_Cyl_Plane (V : Real_Array) return Evaluation is
     (Ev_Membrane (V, Tube, Plane_Strain));
   function Ev_Mem_Sphere (V : Real_Array) return Evaluation is
     (Ev_Membrane (V, Sphere, Closed));

   function Membrane_Eval (Wall : Shape; Ends : End_Condition) return Evaluator is
     (if Wall = Sphere then Ev_Mem_Sphere'Access
      else (case Ends is
               when Open => Ev_Mem_Cyl_Open'Access,
               when Closed => Ev_Mem_Cyl_Closed'Access,
               when Plane_Strain => Ev_Mem_Cyl_Plane'Access));

   Mem_Names : constant Name_Array (1 .. 3) := (Name ("p"), Name ("r"), Name ("t"));
   Mem_Ranges : constant Range_Array (1 .. 3) := (Any_Value, Positive_Value, Positive_Value);

   function Thin_Wall_Membrane_Stresses
     (P, R, T : Real; Wall : Shape; Ends : End_Condition) return Membrane_Result
   is
      Ev : constant Evaluation := Membrane_Eval (Wall, Ends) ((P, R, T));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Hoop => Ev.V (1), Axial => Ev.V (2), Radial => Ev.V (3));
   end Thin_Wall_Membrane_Stresses;

   function Thin_Wall_Membrane_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Wall : Shape; Ends : End_Condition;
      Correlation : Matrix := No_Correlation) return Propagated_Set is
     (Propagate (Mem_Names, Mem_Ranges, Values, Std_Devs, Correlation,
                 Membrane_Eval (Wall, Ends)));

   function Thin_Wall_Membrane_Stresses_U
     (P, R, T : Measured; Wall : Shape; Ends : End_Condition) return Propagated_Set is
     (Thin_Wall_Membrane_Stresses_Propagate
        ((P.Value, R.Value, T.Value), (P.Std_Dev, R.Std_Dev, T.Std_Dev), Wall, Ends));

   ---------------------------------------------------------------------------
   --  Bore check

   pragma Annotate (Gnatcheck, Exempt_On, "Metrics_Cyclomatic_Complexity",
                    "one formula with its range checks; a split would hide its form");
   function Ev_Bore (V : Real_Array; Ends : End_Condition) return Evaluation is
      E     : Evaluation;
      Check : Outcome;
      Sz    : Real;
      Dsz   : Real_Array (1 .. 5);
   begin
      if V'Length /= 6 then
         return Bad (Failure (Out_Of_Range, "values"), 6, 6);
      end if;
      declare
         Pi : constant Real := V (V'First);
         Po : constant Real := V (V'First + 1);
         A  : constant Real := V (V'First + 2);
         B  : constant Real := V (V'First + 3);
         Nu : constant Real := V (V'First + 4);
         Sy : constant Real := V (V'First + 5);
      begin
         Check := Need_Positive (Sy, "Sy");
         if Check.Status /= Ok then
            return Bad (Check, 6, 6);
         end if;
         Axial (Ends, (Pi, Po, A, B, Nu), Check, Sz, Dsz);
         if Check.Status /= Ok then
            return Bad (Check, 6, 6);
         end if;
         declare
            D  : constant Real := (B - A) * (B + A);
            St : constant Real := (Pi * (A * A + B * B) - 2.0 * Po * B * B) / D;
            S  : constant Real_Array (1 .. 3) := (-Pi, St, Sz);
            G  : Matrix (1 .. 3, 1 .. 6) := (others => (others => 0.0));
            D1 : constant Real := S (1) - S (2);
            D2 : constant Real := S (2) - S (3);
            D3 : constant Real := S (3) - S (1);
            Q  : constant Real := (D1 * D1 + D2 * D2 + D3 * D3) / 2.0;
            Vm : constant Real := Sqrt (Q);
            Imax : Positive := 1;
            Imin : Positive := 1;
            Tmax, Tmin : Real;
            Max_N, Min_N : Natural := 0;
         begin
            G (1, 1) := -1.0;
            G (2, 1) := (A * A + B * B) / D;
            G (2, 2) := -2.0 * B * B / D;
            G (2, 3) := (2.0 * A * Pi + 2.0 * A * St) / D;
            G (2, 4) := (2.0 * B * Pi - 4.0 * Po * B - 2.0 * B * St) / D;
            for I in 1 .. 5 loop
               G (3, I) := Dsz (I);
            end loop;
            E.N := 6;
            E.M := 6;
            for K in 1 .. 3 loop
               E.V (K) := S (K);
               for I in 1 .. 6 loop
                  E.G (K, I) := G (K, I);
               end loop;
            end loop;
            E.V (4) := Vm;
            for K in 2 .. 3 loop
               if S (K) > S (Imax) then
                  Imax := K;
               end if;
               if S (K) < S (Imin) then
                  Imin := K;
               end if;
            end loop;
            Tmax := S (Imax);
            Tmin := S (Imin);
            E.V (5) := Tmax - Tmin;
            for K in 1 .. 3 loop
               if S (K) = Tmax then
                  Max_N := Max_N + 1;
               end if;
               if S (K) = Tmin then
                  Min_N := Min_N + 1;
               end if;
            end loop;
            if Max_N > 1 or else Min_N > 1 then
               E.Not_Available (5) := True;
               E.Unavail_Reason (5) :=
                 Name ("the Tresca stress has a corner where two principal stresses are equal");
            else
               for I in 1 .. 6 loop
                  E.G (5, I) := G (Imax, I) - G (Imin, I);
               end loop;
            end if;
            if Vm = 0.0 then
               E.Not_Available (4) := True;
               E.Unavail_Reason (4) :=
                 Name ("the von Mises stress is 0 and its square root has no derivative");
               E.Not_Available (6) := True;
               E.Unavail_Reason (6) :=
                 Name ("the safety factor is infinite where the von Mises stress is 0");
               E.V (6) := Inf;
            else
               for I in 1 .. 6 loop
                  E.G (4, I) :=
                    (D1 * (G (1, I) - G (2, I)) + D2 * (G (2, I) - G (3, I))
                     + D3 * (G (3, I) - G (1, I))) / (2.0 * Vm);
               end loop;
               E.V (6) := Sy / Vm;
               for I in 1 .. 6 loop
                  E.G (6, I) := -Sy * E.G (4, I) / (Vm * Vm);
               end loop;
               E.G (6, 6) := 1.0 / Vm;
            end if;
         end;
      end;
      for K in 1 .. 5 loop
         if not Is_Finite (E.V (K)) then
            return Bad (Failure (Not_Finite, "p_i"), 6, 6);
         end if;
      end loop;
      for K in 1 .. 6 loop
         for I in 1 .. 6 loop
            if not Is_Finite (E.G (K, I)) then
               return Bad (Failure (Not_Finite, "p_i"), 6, 6);
            end if;
         end loop;
      end loop;
      return E;
   end Ev_Bore;
   pragma Annotate (Gnatcheck, Exempt_Off, "Metrics_Cyclomatic_Complexity");

   function Ev_Bore_Open (V : Real_Array) return Evaluation is (Ev_Bore (V, Open));
   function Ev_Bore_Closed (V : Real_Array) return Evaluation is (Ev_Bore (V, Closed));
   function Ev_Bore_Plane (V : Real_Array) return Evaluation is (Ev_Bore (V, Plane_Strain));

   function Bore_Eval (Ends : End_Condition) return Evaluator is
     (case Ends is
         when Open => Ev_Bore_Open'Access,
         when Closed => Ev_Bore_Closed'Access,
         when Plane_Strain => Ev_Bore_Plane'Access);

   Bore_Names : constant Name_Array (1 .. 6) :=
     (Name ("p_i"), Name ("p_o"), Name ("r_i"), Name ("r_o"), Name ("nu"), Name ("Sy"));
   Bore_Ranges : constant Range_Array (1 .. 6) :=
     (Any_Value, Any_Value, Positive_Value, Positive_Value, Nu_Range, Positive_Value);

   function Thick_Cylinder_Bore_Check
     (P_I, P_O, R_I, R_O, Nu, Sy : Real; Ends : End_Condition) return Bore_Result
   is
      Ev : constant Evaluation := Bore_Eval (Ends) ((P_I, P_O, R_I, R_O, Nu, Sy));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Radial => Ev.V (1), Hoop => Ev.V (2), Axial => Ev.V (3),
              Von_Mises => Ev.V (4), Tresca => Ev.V (5), Safety_Factor => Ev.V (6));
   end Thick_Cylinder_Bore_Check;

   function Thick_Cylinder_Bore_Check_Propagate
     (Values, Std_Devs : Real_Array; Ends : End_Condition;
      Correlation : Matrix := No_Correlation) return Propagated_Set is
     (Propagate (Bore_Names, Bore_Ranges, Values, Std_Devs, Correlation, Bore_Eval (Ends)));

   function Thick_Cylinder_Bore_Check_U
     (P_I, P_O, R_I, R_O, Nu, Sy : Measured; Ends : End_Condition) return Propagated_Set is
     (Thick_Cylinder_Bore_Check_Propagate
        ((P_I.Value, P_O.Value, R_I.Value, R_O.Value, Nu.Value, Sy.Value),
         (P_I.Std_Dev, P_O.Std_Dev, R_I.Std_Dev, R_O.Std_Dev, Nu.Std_Dev, Sy.Std_Dev), Ends));

   ---------------------------------------------------------------------------
   --  Compound cylinder stresses

   function Ev_Compound (V : Real_Array) return Evaluation is
      E : Evaluation;
   begin
      if V'Length /= 11 then
         return Bad (Failure (Out_Of_Range, "values"), 11, 2);
      end if;
      declare
         Interference : constant Real := V (V'First);
         Pi    : constant Real := V (V'First + 1);
         Po    : constant Real := V (V'First + 2);
         Ri    : constant Real := V (V'First + 3);
         Rc    : constant Real := V (V'First + 4);
         Ro    : constant Real := V (V'First + 5);
         Ei    : constant Real := V (V'First + 6);
         Nui   : constant Real := V (V'First + 7);
         Eo    : constant Real := V (V'First + 8);
         Nuo   : constant Real := V (V'First + 9);
         R     : constant Real := V (V'First + 10);
         Check : Outcome;
         Pc    : Real;
         Gpc   : Real_Array (1 .. 8);
         Wi    : constant array (1 .. 5) of Positive := (2, 3, 4, 6, 11);
         Map   : constant array (1 .. 8) of Positive := (1, 4, 5, 6, 7, 8, 9, 10);
      begin
         Check := Need_Finite (Pi, "p_i");
         if Check.Status = Ok then
            Check := Need_Finite (Po, "p_o");
         end if;
         if Check.Status = Ok
           and then (Pi /= 0.0 or else Po /= 0.0) and then (Ei /= Eo or else Nui /= Nuo)
         then
            --  With two materials the pressure p_i also changes the contact pressure.
            Check := Failure (Out_Of_Range, "E_outer");
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 11, 2);
         end if;
         declare
            Whole : constant Evaluation := Lame_Pair (2, (Pi, Po, Ri, Ro, R));
         begin
            if Whole.Status.Status /= Ok then
               return Bad (Whole.Status, 11, 2);
            end if;
            Fit_Pressure ((Interference, Ri, Rc, Ro, Ei, Nui, Eo, Nuo), Check, Pc, Gpc);
            if Check.Status /= Ok then
               return Bad (Check, 11, 2);
            end if;
            declare
               Inner : constant Boolean := R <= Rc;
               Fit   : constant Evaluation :=
                 (if Inner then Lame_Pair (2, (0.0, Pc, Ri, Rc, R))
                  else Lame_Pair (2, (Pc, 0.0, Rc, Ro, R)));
               Ia    : constant Positive := (if Inner then 4 else 5);
               Ib    : constant Positive := (if Inner then 5 else 6);
               Ipc   : constant Positive := (if Inner then 2 else 1);
            begin
               if Fit.Status.Status /= Ok then
                  return Bad (Fit.Status, 11, 2);
               end if;
               E.N := 11;
               E.M := 2;
               for K in 1 .. 2 loop
                  E.V (K) := Whole.V (K) + Fit.V (K);
                  for J in 1 .. 5 loop
                     E.G (K, Wi (J)) := E.G (K, Wi (J)) + Whole.G (K, J);
                  end loop;
                  E.G (K, Ia) := E.G (K, Ia) + Fit.G (K, 3);
                  E.G (K, Ib) := E.G (K, Ib) + Fit.G (K, 4);
                  E.G (K, 11) := E.G (K, 11) + Fit.G (K, 5);
                  for J in 1 .. 8 loop
                     E.G (K, Map (J)) := E.G (K, Map (J)) + Fit.G (K, Ipc) * Gpc (J);
                  end loop;
               end loop;
            end;
         end;
      end;
      return Finite_Or_Error (E, "r");
   end Ev_Compound;

   Compound_Names : constant Name_Array (1 .. 11) :=
     (Name ("delta"), Name ("p_i"), Name ("p_o"), Name ("r_i"), Name ("r_c"), Name ("r_o"),
      Name ("E_inner"), Name ("nu_inner"), Name ("E_outer"), Name ("nu_outer"), Name ("r"));
   Compound_Ranges : constant Range_Array (1 .. 11) :=
     (Positive_Value, Any_Value, Any_Value, Positive_Value, Positive_Value, Positive_Value,
      Positive_Value, Nu_Range, Positive_Value, Nu_Range, Positive_Value);

   function Compound_Cylinder_Stresses
     (Interference, P_I, P_O, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer, R : Real)
      return Compound_Result
   is
      Ev : constant Evaluation :=
        Ev_Compound ((Interference, P_I, P_O, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer, R));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Radial => Ev.V (1), Hoop => Ev.V (2));
   end Compound_Cylinder_Stresses;

   function Compound_Cylinder_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (Compound_Names, Compound_Ranges, Values, Std_Devs, Correlation,
                 Ev_Compound'Access));

   function Compound_Cylinder_Stresses_U
     (Interference, P_I, P_O, R_I, R_C, R_O, E_Inner, Nu_Inner, E_Outer, Nu_Outer, R : Measured)
      return Propagated_Set is
     (Compound_Cylinder_Stresses_Propagate
        ((Interference.Value, P_I.Value, P_O.Value, R_I.Value, R_C.Value, R_O.Value, E_Inner.Value,
          Nu_Inner.Value, E_Outer.Value, Nu_Outer.Value, R.Value),
         (Interference.Std_Dev, P_I.Std_Dev, P_O.Std_Dev, R_I.Std_Dev, R_C.Std_Dev, R_O.Std_Dev,
          E_Inner.Std_Dev, Nu_Inner.Std_Dev, E_Outer.Std_Dev, Nu_Outer.Std_Dev, R.Std_Dev)));

end Ricemath_Pressure.Cylinder;
