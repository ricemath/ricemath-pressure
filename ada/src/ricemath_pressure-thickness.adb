with Ada.Numerics;
with Ada.Numerics.Long_Elementary_Functions; use Ada.Numerics.Long_Elementary_Functions;
with Ricemath_Pressure.Engine; use Ricemath_Pressure.Engine;

package body Ricemath_Pressure.Thickness is

   Tie        : constant Real := 1.0E-12;   --  relative tolerance for equal candidates
   Clamped_K  : constant Real := Real (3) / Real (4);
   Free_K     : constant Real := Real (3) / Real (8);
   Half_Pi    : constant Real := Ada.Numerics.Pi / 2.0;
   Quarter_Pi : constant Real := Ada.Numerics.Pi / 4.0;

   Nn : constant Range_Pair := Positive_Value;
   Ps : constant Range_Pair := Positive_Value;
   Ef : constant Range_Pair := (Low => 0.0, High => 1.0);
   An : constant Range_Pair := (Low => 0.0, High => Half_Pi);
   Nu_Range : constant Range_Pair := (Low => -1.0, High => 0.5);

   Tie_Reason : constant String := "the largest stress changes its place near this head shape";
   Area_Reason : constant String := "a spare area is 0 at this thickness and has no single derivative";

   type Outcome_List is array (Positive range <>) of Outcome;
   type Index_List is array (Positive range <>) of Positive;

   --  The first failure of the checks, in order, or Success.
   function First_Failure (List : Outcome_List) return Outcome is
   begin
      for Item of List loop
         if Item.Status /= Ok then
            return Item;
         end if;
      end loop;
      return Success;
   end First_Failure;

   function Need_Nonneg (X : Real; Argument : String) return Outcome is
     (if Is_Finite (X) and then X >= 0.0 then Success else Failure (Out_Of_Range, Argument));

   function Need_Eff (E : Real) return Outcome is
     (if Is_Finite (E) and then E > 0.0 and then E <= 1.0 then Success
      else Failure (Out_Of_Range, "e"));

   function Need_Angle (A : Real) return Outcome is
     (if Is_Finite (A) and then A >= 0.0 and then A < Half_Pi then Success
      else Failure (Out_Of_Range, "alpha"));

   function Bad (Status : Outcome; N, M : Natural) return Evaluation is
      Result : Evaluation;
   begin
      Result.Status := Status;
      Result.N := N;
      Result.M := M;
      return Result;
   end Bad;

   function Wrong_Count (V : Real_Array; N : Natural) return Boolean is (V'Length /= N);

   --  Value number I of V (the first value is number 1).
   function At_I (V : Real_Array; I : Positive) return Real is (V (V'First + I - 1));

   --  One output: R * F with the gradient for [p, r, s, e].
   function Forward (V : Real_Array; F, Dfdp, Dfdw : Real) return Evaluation is
      R : constant Real := At_I (V, 2);
      S : constant Real := At_I (V, 3);
      E : constant Real := At_I (V, 4);
      Ev : Evaluation;
   begin
      Ev.N := 4;
      Ev.M := 1;
      Ev.V (1) := R * F;
      Ev.G (1, 1) := R * Dfdp;
      Ev.G (1, 2) := F;
      Ev.G (1, 3) := R * Dfdw * E;
      Ev.G (1, 4) := R * Dfdw * S;
      return Finite_Or_Error (Ev, "p");
   end Forward;

   --  One output: P = w F (x), x = t / r, inputs [t, r, s, e].
   function Inverse (V : Real_Array; F, Dfdx : Real) return Evaluation is
      T : constant Real := At_I (V, 1);
      R : constant Real := At_I (V, 2);
      S : constant Real := At_I (V, 3);
      E : constant Real := At_I (V, 4);
      W : constant Real := S * E;
      X : constant Real := T / R;
      Ev : Evaluation;
   begin
      Ev.N := 4;
      Ev.M := 1;
      Ev.V (1) := W * F;
      Ev.G (1, 1) := W * Dfdx / R;
      Ev.G (1, 2) := -X * W * Dfdx / R;
      Ev.G (1, 3) := E * F;
      Ev.G (1, 4) := S * F;
      return Finite_Or_Error (Ev, "t");
   end Inverse;

   function Check_P_R_W (V : Real_Array; Name_1 : String) return Outcome is
     (First_Failure
        ([Need_Nonneg (At_I (V, 1), Name_1), Need_Positive (At_I (V, 2), "r"),
          Need_Positive (At_I (V, 3), "s"), Need_Eff (At_I (V, 4))]));

   --  A cube root with one Newton step (the power operator alone loses a digit).
   function Cube_Root (X : Real) return Real is
      K : Real := X ** (1.0 / 3.0);
   begin
      K := K - (K * K * K - X) / (3.0 * K * K);
      return K;
   end Cube_Root;

   ---------------------------------------------------------------------------
   --  Cylinder, hoop stress

   function Ev_Cyl_Hoop_T (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 4) then
         return Bad (Failure (Out_Of_Range, "values"), 4, 1);
      end if;
      declare
         Check : Outcome := Check_P_R_W (V, "p");
         P : constant Real := At_I (V, 1);
         W : constant Real := At_I (V, 3) * At_I (V, 4);
      begin
         if Check.Status = Ok and then P >= W then
            Check := Failure (Out_Of_Range, "p");
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 4, 1);
         end if;
         declare
            Sq  : constant Real := Sqrt ((W + P) / (W - P));
            F   : constant Real := 2.0 * P / ((W - P) * (Sq + 1.0));
            Den : constant Real := Sq * (W - P) * (W - P);
         begin
            return Forward (V, F, W / Den, -P / Den);
         end;
      end;
   end Ev_Cyl_Hoop_T;

   function Ev_Cyl_Hoop_P (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 4) then
         return Bad (Failure (Out_Of_Range, "values"), 4, 1);
      end if;
      declare
         Check : constant Outcome := Check_P_R_W (V, "t");
      begin
         if Check.Status /= Ok then
            return Bad (Check, 4, 1);
         end if;
         declare
            X : constant Real := At_I (V, 1) / At_I (V, 2);
            Y : constant Real := X * (X + 2.0);
         begin
            return Inverse (V, Y / (Y + 2.0), 2.0 * (2.0 * X + 2.0) / ((Y + 2.0) * (Y + 2.0)));
         end;
      end;
   end Ev_Cyl_Hoop_P;

   ---------------------------------------------------------------------------
   --  Cylinder, axial stress

   function Ev_Cyl_Axial_T (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 4) then
         return Bad (Failure (Out_Of_Range, "values"), 4, 1);
      end if;
      declare
         Check : constant Outcome := Check_P_R_W (V, "p");
      begin
         if Check.Status /= Ok then
            return Bad (Check, 4, 1);
         end if;
         declare
            P  : constant Real := At_I (V, 1);
            W  : constant Real := At_I (V, 3) * At_I (V, 4);
            Sq : constant Real := Sqrt (1.0 + P / W);
            F  : constant Real := (P / W) / (Sq + 1.0);
         begin
            return Forward (V, F, 1.0 / (2.0 * Sq * W), -P / (2.0 * Sq * W * W));
         end;
      end;
   end Ev_Cyl_Axial_T;

   function Ev_Cyl_Axial_P (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 4) then
         return Bad (Failure (Out_Of_Range, "values"), 4, 1);
      end if;
      declare
         Check : constant Outcome := Check_P_R_W (V, "t");
      begin
         if Check.Status /= Ok then
            return Bad (Check, 4, 1);
         end if;
         declare
            X : constant Real := At_I (V, 1) / At_I (V, 2);
         begin
            return Inverse (V, X * (X + 2.0), 2.0 * X + 2.0);
         end;
      end;
   end Ev_Cyl_Axial_P;

   ---------------------------------------------------------------------------
   --  Sphere

   function Ev_Sphere_T (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 4) then
         return Bad (Failure (Out_Of_Range, "values"), 4, 1);
      end if;
      declare
         Check : Outcome := Check_P_R_W (V, "p");
         P : constant Real := At_I (V, 1);
         W : constant Real := At_I (V, 3) * At_I (V, 4);
      begin
         if Check.Status = Ok and then P >= 2.0 * W then
            Check := Failure (Out_Of_Range, "p");
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 4, 1);
         end if;
         declare
            Q    : constant Real := 2.0 * W - P;
            K    : constant Real := Cube_Root (2.0 * (W + P) / Q);
            F    : constant Real := 3.0 * P / (Q * (K * K + K + 1.0));
            Dfdc : constant Real := 1.0 / (3.0 * K * K);
         begin
            return Forward (V, F, Dfdc * 6.0 * W / (Q * Q), -Dfdc * 6.0 * P / (Q * Q));
         end;
      end;
   end Ev_Sphere_T;

   function Ev_Sphere_P (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 4) then
         return Bad (Failure (Out_Of_Range, "values"), 4, 1);
      end if;
      declare
         Check : constant Outcome := Check_P_R_W (V, "t");
      begin
         if Check.Status /= Ok then
            return Bad (Check, 4, 1);
         end if;
         declare
            X : constant Real := At_I (V, 1) / At_I (V, 2);
            N : constant Real := X * (X * X + 3.0 * X + 3.0);
            D : constant Real := (N + 3.0) * (N + 3.0);
         begin
            return Inverse (V, 2.0 * N / (N + 3.0), 6.0 / D * 3.0 * (1.0 + X) * (1.0 + X));
         end;
      end;
   end Ev_Sphere_P;

   ---------------------------------------------------------------------------
   --  Ellipsoidal head

   type Max_Stress is record
      M, Ma, Mb : Real;
      Tied      : Boolean;
   end record;

   --  The largest stress for P = 1, t = 1 and its derivatives for A and B.
   function Ell_Max (A, B : Real) return Max_Stress is
      G  : constant Real := A - A * A * A / (2.0 * B * B);
      Sg : constant Real := (if G < 0.0 then -1.0 else 1.0);
      type Cand is record
         V, Da, Db : Real;
      end record;
      C : constant array (1 .. 3) of Cand :=
        [(A * A / (2.0 * B), A / B, -A * A / (2.0 * B * B)),
         (A / 2.0, 0.5, 0.0),
         (Sg * G, Sg * (1.0 - 3.0 * A * A / (2.0 * B * B)), Sg * A * A * A / (B * B * B))];
      Best : Positive := 1;
      Tied : Boolean := False;
   begin
      for I in 2 .. 3 loop
         if C (I).V > C (Best).V then
            Best := I;
         end if;
      end loop;
      for I in 1 .. 3 loop
         if I /= Best and then abs (C (Best).V - C (I).V) <= Tie * C (Best).V then
            Tied := True;
         end if;
      end loop;
      return (M => C (Best).V, Ma => C (Best).Da, Mb => C (Best).Db, Tied => Tied);
   end Ell_Max;

   function Check_Head (P, A, B : Real) return Outcome is
     (First_Failure
        ([Need_Nonneg (P, "p"), Need_Positive (A, "a"), Need_Positive (B, "b")]));

   function Ev_Ell_Stress (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 4) then
         return Bad (Failure (Out_Of_Range, "values"), 4, 3);
      end if;
      declare
         P : constant Real := At_I (V, 1);
         A : constant Real := At_I (V, 2);
         B : constant Real := At_I (V, 3);
         T : constant Real := At_I (V, 4);
         Check : constant Outcome :=
           First_Failure ([Check_Head (P, A, B), Need_Positive (T, "t")]);
      begin
         if Check.Status /= Ok then
            return Bad (Check, 4, 3);
         end if;
         declare
            K     : constant Real := 1.0 - A * A / (2.0 * B * B);
            Crown : constant Real := P * A * A / (2.0 * B * T);
            Mer   : constant Real := P * A / (2.0 * T);
            Hoop  : constant Real := P * A * K / T;
            Ev    : Evaluation;
         begin
            Ev.N := 4;
            Ev.M := 3;
            Ev.V (1) := Crown;
            Ev.V (2) := Mer;
            Ev.V (3) := Hoop;
            Ev.G (1, 1) := A * A / (2.0 * B * T);
            Ev.G (1, 2) := P * A / (B * T);
            Ev.G (1, 3) := -Crown / B;
            Ev.G (1, 4) := -Crown / T;
            Ev.G (2, 1) := A / (2.0 * T);
            Ev.G (2, 2) := P / (2.0 * T);
            Ev.G (2, 3) := 0.0;
            Ev.G (2, 4) := -Mer / T;
            Ev.G (3, 1) := A * K / T;
            Ev.G (3, 2) := P / T * (1.0 - 3.0 * A * A / (2.0 * B * B));
            Ev.G (3, 3) := P * A * A * A / (B * B * B * T);
            Ev.G (3, 4) := -Hoop / T;
            return Finite_Or_Error (Ev, "p");
         end;
      end;
   end Ev_Ell_Stress;

   function Ev_Ell_T (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 5) then
         return Bad (Failure (Out_Of_Range, "values"), 5, 1);
      end if;
      declare
         P : constant Real := At_I (V, 1);
         A : constant Real := At_I (V, 2);
         B : constant Real := At_I (V, 3);
         S : constant Real := At_I (V, 4);
         E : constant Real := At_I (V, 5);
         Check : constant Outcome :=
           First_Failure ([Check_Head (P, A, B), Need_Positive (S, "s"), Need_Eff (E)]);
      begin
         if Check.Status /= Ok then
            return Bad (Check, 5, 1);
         end if;
         declare
            W  : constant Real := S * E;
            Mx : constant Max_Stress := Ell_Max (A, B);
            T  : constant Real := P * Mx.M / W;
            Ev : Evaluation;
         begin
            Ev.N := 5;
            Ev.M := 1;
            Ev.V (1) := T;
            Ev.G (1, 1) := Mx.M / W;
            Ev.G (1, 2) := P * Mx.Ma / W;
            Ev.G (1, 3) := P * Mx.Mb / W;
            Ev.G (1, 4) := -T / S;
            Ev.G (1, 5) := -T / E;
            if Mx.Tied then
               Ev.Not_Available (1) := True;
               Ev.Unavail_Reason (1) := Name (Tie_Reason);
            end if;
            return Finite_Or_Error (Ev, "p");
         end;
      end;
   end Ev_Ell_T;

   function Ev_Ell_P (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 5) then
         return Bad (Failure (Out_Of_Range, "values"), 5, 1);
      end if;
      declare
         T : constant Real := At_I (V, 1);
         A : constant Real := At_I (V, 2);
         B : constant Real := At_I (V, 3);
         S : constant Real := At_I (V, 4);
         E : constant Real := At_I (V, 5);
         Check : constant Outcome :=
           First_Failure
             ([Need_Nonneg (T, "t"), Check_Head (0.0, A, B), Need_Positive (S, "s"),
               Need_Eff (E)]);
      begin
         if Check.Status /= Ok then
            return Bad (Check, 5, 1);
         end if;
         declare
            W  : constant Real := S * E;
            Mx : constant Max_Stress := Ell_Max (A, B);
            P  : constant Real := W * T / Mx.M;
            Ev : Evaluation;
         begin
            Ev.N := 5;
            Ev.M := 1;
            Ev.V (1) := P;
            Ev.G (1, 1) := W / Mx.M;
            Ev.G (1, 2) := -P * Mx.Ma / Mx.M;
            Ev.G (1, 3) := -P * Mx.Mb / Mx.M;
            Ev.G (1, 4) := P / S;
            Ev.G (1, 5) := P / E;
            if Mx.Tied then
               Ev.Not_Available (1) := True;
               Ev.Unavail_Reason (1) := Name (Tie_Reason);
            end if;
            return Finite_Or_Error (Ev, "t");
         end;
      end;
   end Ev_Ell_P;

   ---------------------------------------------------------------------------
   --  Conical shell

   function Ev_Cone_Stress (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 4) then
         return Bad (Failure (Out_Of_Range, "values"), 4, 2);
      end if;
      declare
         P  : constant Real := At_I (V, 1);
         R  : constant Real := At_I (V, 2);
         T  : constant Real := At_I (V, 3);
         Al : constant Real := At_I (V, 4);
         Check : constant Outcome :=
           First_Failure
             ([Need_Nonneg (P, "p"), Need_Positive (R, "r"), Need_Positive (T, "t"),
               Need_Angle (Al)]);
      begin
         if Check.Status /= Ok then
            return Bad (Check, 4, 2);
         end if;
         declare
            C  : constant Real := Cos (Al);
            H  : constant Real := P * R / (T * C);
            Tn : constant Real := Tan (Al);
            Ev : Evaluation;
         begin
            Ev.N := 4;
            Ev.M := 2;
            Ev.V (1) := H;
            Ev.V (2) := H / 2.0;
            Ev.G (1, 1) := R / (T * C);
            Ev.G (1, 2) := P / (T * C);
            Ev.G (1, 3) := -H / T;
            Ev.G (1, 4) := H * Tn;
            Ev.G (2, 1) := R / (2.0 * T * C);
            Ev.G (2, 2) := P / (2.0 * T * C);
            Ev.G (2, 3) := -H / (2.0 * T);
            Ev.G (2, 4) := H * Tn / 2.0;
            return Finite_Or_Error (Ev, "alpha");
         end;
      end;
   end Ev_Cone_Stress;

   function Ev_Cone_T (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 5) then
         return Bad (Failure (Out_Of_Range, "values"), 5, 1);
      end if;
      declare
         P  : constant Real := At_I (V, 1);
         R  : constant Real := At_I (V, 2);
         S  : constant Real := At_I (V, 3);
         E  : constant Real := At_I (V, 4);
         Al : constant Real := At_I (V, 5);
         Check : constant Outcome :=
           First_Failure
             ([Need_Nonneg (P, "p"), Need_Positive (R, "r"), Need_Positive (S, "s"),
               Need_Eff (E), Need_Angle (Al)]);
      begin
         if Check.Status /= Ok then
            return Bad (Check, 5, 1);
         end if;
         declare
            C  : constant Real := Cos (Al);
            W  : constant Real := S * E;
            T  : constant Real := P * R / (W * C);
            Ev : Evaluation;
         begin
            Ev.N := 5;
            Ev.M := 1;
            Ev.V (1) := T;
            Ev.G (1, 1) := R / (W * C);
            Ev.G (1, 2) := P / (W * C);
            Ev.G (1, 3) := -T / S;
            Ev.G (1, 4) := -T / E;
            Ev.G (1, 5) := T * Tan (Al);
            return Finite_Or_Error (Ev, "p");
         end;
      end;
   end Ev_Cone_T;

   function Ev_Cone_P (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 5) then
         return Bad (Failure (Out_Of_Range, "values"), 5, 1);
      end if;
      declare
         T  : constant Real := At_I (V, 1);
         R  : constant Real := At_I (V, 2);
         S  : constant Real := At_I (V, 3);
         E  : constant Real := At_I (V, 4);
         Al : constant Real := At_I (V, 5);
         Check : constant Outcome :=
           First_Failure
             ([Need_Nonneg (T, "t"), Need_Positive (R, "r"), Need_Positive (S, "s"),
               Need_Eff (E), Need_Angle (Al)]);
      begin
         if Check.Status /= Ok then
            return Bad (Check, 5, 1);
         end if;
         declare
            C  : constant Real := Cos (Al);
            W  : constant Real := S * E;
            P  : constant Real := W * T * C / R;
            Ev : Evaluation;
         begin
            Ev.N := 5;
            Ev.M := 1;
            Ev.V (1) := P;
            Ev.G (1, 1) := W * C / R;
            Ev.G (1, 2) := -P / R;
            Ev.G (1, 3) := P / S;
            Ev.G (1, 4) := P / E;
            Ev.G (1, 5) := -W * T * Sin (Al) / R;
            return Finite_Or_Error (Ev, "t");
         end;
      end;
   end Ev_Cone_P;

   ---------------------------------------------------------------------------
   --  Flat circular cover

   --  The factor k and its derivative for nu. The range of nu is checked for both edges.
   procedure Cover_K (Edge : Cover_Edge; Nu : Real; Check : out Outcome; K, Dk : out Real) is
   begin
      K := 0.0;
      Dk := 0.0;
      if not (Is_Finite (Nu) and then Nu >= -1.0 and then Nu <= 0.5) then
         Check := Failure (Out_Of_Range, "nu");
         return;
      end if;
      Check := Success;
      case Edge is
         when Clamped =>
            K := Clamped_K;
         when Free_Turning =>
            K := Free_K * (3.0 + Nu);
            Dk := Free_K;
      end case;
   end Cover_K;

   function Ev_Cover_T (V : Real_Array; Edge : Cover_Edge) return Evaluation is
   begin
      if Wrong_Count (V, 5) then
         return Bad (Failure (Out_Of_Range, "values"), 5, 1);
      end if;
      declare
         P  : constant Real := At_I (V, 1);
         A  : constant Real := At_I (V, 2);
         S  : constant Real := At_I (V, 3);
         E  : constant Real := At_I (V, 4);
         Check : Outcome :=
           First_Failure
             ([Need_Positive (P, "p"), Need_Positive (A, "a"), Need_Positive (S, "s"),
               Need_Eff (E)]);
         K, Dk : Real;
         Nu_Check : Outcome;
      begin
         Cover_K (Edge, At_I (V, 5), Nu_Check, K, Dk);
         if Check.Status = Ok then
            Check := Nu_Check;
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 5, 1);
         end if;
         declare
            W  : constant Real := S * E;
            T  : constant Real := A * Sqrt (K * P / W);
            Ev : Evaluation;
         begin
            Ev.N := 5;
            Ev.M := 1;
            Ev.V (1) := T;
            Ev.G (1, 1) := T / (2.0 * P);
            Ev.G (1, 2) := T / A;
            Ev.G (1, 3) := -T / (2.0 * S);
            Ev.G (1, 4) := -T / (2.0 * E);
            Ev.G (1, 5) := T * Dk / (2.0 * K);
            return Finite_Or_Error (Ev, "p");
         end;
      end;
   end Ev_Cover_T;

   function Ev_Cover_P (V : Real_Array; Edge : Cover_Edge) return Evaluation is
   begin
      if Wrong_Count (V, 5) then
         return Bad (Failure (Out_Of_Range, "values"), 5, 1);
      end if;
      declare
         T  : constant Real := At_I (V, 1);
         A  : constant Real := At_I (V, 2);
         S  : constant Real := At_I (V, 3);
         E  : constant Real := At_I (V, 4);
         Check : Outcome :=
           First_Failure
             ([Need_Nonneg (T, "t"), Need_Positive (A, "a"), Need_Positive (S, "s"),
               Need_Eff (E)]);
         K, Dk : Real;
         Nu_Check : Outcome;
      begin
         Cover_K (Edge, At_I (V, 5), Nu_Check, K, Dk);
         if Check.Status = Ok then
            Check := Nu_Check;
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 5, 1);
         end if;
         declare
            W  : constant Real := S * E;
            P  : constant Real := W * T * T / (K * A * A);
            Ev : Evaluation;
         begin
            Ev.N := 5;
            Ev.M := 1;
            Ev.V (1) := P;
            Ev.G (1, 1) := 2.0 * W * T / (K * A * A);
            Ev.G (1, 2) := -2.0 * P / A;
            Ev.G (1, 3) := P / S;
            Ev.G (1, 4) := P / E;
            Ev.G (1, 5) := -P * Dk / K;
            return Finite_Or_Error (Ev, "t");
         end;
      end;
   end Ev_Cover_P;

   function Ev_Cover_T_Clamped (V : Real_Array) return Evaluation is (Ev_Cover_T (V, Clamped));
   function Ev_Cover_T_Free (V : Real_Array) return Evaluation is (Ev_Cover_T (V, Free_Turning));
   function Ev_Cover_P_Clamped (V : Real_Array) return Evaluation is (Ev_Cover_P (V, Clamped));
   function Ev_Cover_P_Free (V : Real_Array) return Evaluation is (Ev_Cover_P (V, Free_Turning));

   function Cover_Eval_T (Edge : Cover_Edge) return Evaluator is
     (if Edge = Clamped then Ev_Cover_T_Clamped'Access else Ev_Cover_T_Free'Access);
   function Cover_Eval_P (Edge : Cover_Edge) return Evaluator is
     (if Edge = Clamped then Ev_Cover_P_Clamped'Access else Ev_Cover_P_Free'Access);

   ---------------------------------------------------------------------------
   --  Opening area balance

   function Ev_Opening (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 8) then
         return Bad (Failure (Out_Of_Range, "values"), 8, 6);
      end if;
      declare
         D      : constant Real := At_I (V, 1);
         T_R    : constant Real := At_I (V, 2);
         T      : constant Real := At_I (V, 3);
         Width  : constant Real := At_I (V, 4);
         T_N    : constant Real := At_I (V, 5);
         T_RN   : constant Real := At_I (V, 6);
         Height : constant Real := At_I (V, 7);
         Extra  : constant Real := At_I (V, 8);
         Check : Outcome :=
           First_Failure
             ([Need_Positive (D, "d"), Need_Nonneg (T_R, "t_r"), Need_Positive (T, "t"),
               Need_Finite (Width, "width")]);
      begin
         if Check.Status = Ok and then Width <= D then
            Check := Failure (Out_Of_Range, "width");
         end if;
         if Check.Status = Ok then
            Check :=
              First_Failure
                ([Need_Nonneg (T_N, "t_n"), Need_Nonneg (T_RN, "t_rn"),
                  Need_Nonneg (Height, "height"), Need_Nonneg (Extra, "extra")]);
         end if;
         if Check.Status /= Ok then
            return Bad (Check, 8, 6);
         end if;
         declare
            Ds : constant Real := T - T_R;
            Dn : constant Real := T_N - T_RN;
            Ev : Evaluation;
         begin
            Ev.N := 8;
            Ev.M := 6;
            Ev.V (1) := D * T_R;
            Ev.G (1, 1) := T_R;
            Ev.G (1, 2) := D;
            if Ds > 0.0 then
               Ev.V (2) := (Width - D) * Ds;
               Ev.G (2, 1) := -Ds;
               Ev.G (2, 2) := -(Width - D);
               Ev.G (2, 3) := Width - D;
               Ev.G (2, 4) := Ds;
            end if;
            if Dn > 0.0 then
               Ev.V (3) := 2.0 * Height * Dn;
               Ev.G (3, 5) := 2.0 * Height;
               Ev.G (3, 6) := -2.0 * Height;
               Ev.G (3, 7) := 2.0 * Dn;
            end if;
            Ev.V (4) := Extra;
            Ev.G (4, 8) := 1.0;
            Ev.V (5) := Ev.V (2) + Ev.V (3) + Ev.V (4);
            Ev.V (6) := Ev.V (5) - Ev.V (1);
            for I in 1 .. 8 loop
               Ev.G (5, I) := Ev.G (2, I) + Ev.G (3, I) + Ev.G (4, I);
               Ev.G (6, I) := Ev.G (5, I) - Ev.G (1, I);
            end loop;
            if Ds = 0.0 then
               for K of Index_List'(2, 5, 6) loop
                  Ev.Not_Available (K) := True;
                  Ev.Unavail_Reason (K) := Name (Area_Reason);
               end loop;
            end if;
            if Dn = 0.0 then
               for K of Index_List'(3, 5, 6) loop
                  Ev.Not_Available (K) := True;
                  Ev.Unavail_Reason (K) := Name (Area_Reason);
               end loop;
            end if;
            return Finite_Or_Error (Ev, "d");
         end;
      end;
   end Ev_Opening;

   ---------------------------------------------------------------------------
   --  Flange bolts

   function Ev_Bolts (V : Real_Array) return Evaluation is
   begin
      if Wrong_Count (V, 6) then
         return Bad (Failure (Out_Of_Range, "values"), 6, 4);
      end if;
      declare
         G  : constant Real := At_I (V, 1);
         B  : constant Real := At_I (V, 2);
         P  : constant Real := At_I (V, 3);
         So : constant Real := At_I (V, 4);
         Ss : constant Real := At_I (V, 5);
         Sb : constant Real := At_I (V, 6);
         Check : constant Outcome :=
           First_Failure
             ([Need_Positive (G, "g"), Need_Positive (B, "b"), Need_Nonneg (P, "p"),
               Need_Nonneg (So, "gasket_stress_operation"),
               Need_Nonneg (Ss, "gasket_stress_seating"), Need_Positive (Sb, "bolt_stress")]);
      begin
         if Check.Status /= Ok then
            return Bad (Check, 6, 4);
         end if;
         declare
            Pi : constant Real := Ada.Numerics.Pi;
            Op : constant Real := Quarter_Pi * G * G * P + Pi * B * G * So;
            Se : constant Real := Pi * B * G * Ss;
            First : constant Boolean := Op >= Se;
            Gov : constant Real := (if First then Op else Se);
            Area : constant Real := Gov / Sb;
            Ev : Evaluation;
         begin
            Ev.N := 6;
            Ev.M := 4;
            Ev.V (1) := Op;
            Ev.G (1, 1) := 2.0 * Quarter_Pi * G * P + Pi * B * So;
            Ev.G (1, 2) := Pi * G * So;
            Ev.G (1, 3) := Quarter_Pi * G * G;
            Ev.G (1, 4) := Pi * B * G;
            Ev.V (2) := Se;
            Ev.G (2, 1) := Pi * B * Ss;
            Ev.G (2, 2) := Pi * G * Ss;
            Ev.G (2, 5) := Pi * B * G;
            Ev.V (3) := Gov;
            for I in 1 .. 6 loop
               Ev.G (3, I) := (if First then Ev.G (1, I) else Ev.G (2, I));
            end loop;
            Ev.V (4) := Area;
            for I in 1 .. 5 loop
               Ev.G (4, I) := Ev.G (3, I) / Sb;
            end loop;
            Ev.G (4, 6) := -Area / Sb;
            if abs (Op - Se) <= Tie * Gov then
               for K of Index_List'(3, 4) loop
                  Ev.Not_Available (K) := True;
                  Ev.Unavail_Reason (K) := Name ("the operating and the seating load are equal here");
               end loop;
            end if;
            return Finite_Or_Error (Ev, "g");
         end;
      end;
   end Ev_Bolts;

   ---------------------------------------------------------------------------
   --  Names and ranges of the inputs

   function N (Text : String) return Names.Bounded_String renames Name;

   Names_PRSE  : constant Name_Array (1 .. 4) := [N ("p"), N ("r"), N ("s"), N ("e")];
   Names_TRSE  : constant Name_Array (1 .. 4) := [N ("t"), N ("r"), N ("s"), N ("e")];
   Names_PABSE : constant Name_Array (1 .. 5) := [N ("p"), N ("a"), N ("b"), N ("s"), N ("e")];
   Names_TABSE : constant Name_Array (1 .. 5) := [N ("t"), N ("a"), N ("b"), N ("s"), N ("e")];
   Names_PRSEA : constant Name_Array (1 .. 5) :=
     [N ("p"), N ("r"), N ("s"), N ("e"), N ("alpha")];
   Names_TRSEA : constant Name_Array (1 .. 5) :=
     [N ("t"), N ("r"), N ("s"), N ("e"), N ("alpha")];
   Names_PASEN : constant Name_Array (1 .. 5) := [N ("p"), N ("a"), N ("s"), N ("e"), N ("nu")];
   Names_TASEN : constant Name_Array (1 .. 5) := [N ("t"), N ("a"), N ("s"), N ("e"), N ("nu")];
   Stress_Names : constant Name_Array (1 .. 4) := [N ("p"), N ("a"), N ("b"), N ("t")];
   Cone_Names   : constant Name_Array (1 .. 4) := [N ("p"), N ("r"), N ("t"), N ("alpha")];
   Opening_Names : constant Name_Array (1 .. 8) :=
     [N ("d"), N ("t_r"), N ("t"), N ("width"), N ("t_n"), N ("t_rn"), N ("height"),
      N ("extra")];
   Bolt_Names : constant Name_Array (1 .. 6) :=
     [N ("g"), N ("b"), N ("p"), N ("gasket_stress_operation"), N ("gasket_stress_seating"),
      N ("bolt_stress")];

   Ranges_4 : constant Range_Array (1 .. 4) := [Nn, Ps, Ps, Ef];
   Ranges_5 : constant Range_Array (1 .. 5) := [Nn, Ps, Ps, Ps, Ef];
   Ranges_Cone : constant Range_Array (1 .. 5) := [Nn, Ps, Ps, Ef, An];
   Ranges_Cover : constant Range_Array (1 .. 5) := [Ps, Ps, Ps, Ef, Nu_Range];
   Stress_Names_Ranges : constant Range_Array (1 .. 4) := [Nn, Ps, Ps, Ps];
   Cone_Names_Ranges   : constant Range_Array (1 .. 4) := [Nn, Ps, Ps, An];
   Opening_Names_Ranges : constant Range_Array (1 .. 8) := [Ps, Nn, Ps, Ps, Nn, Nn, Nn, Nn];
   Bolt_Names_Ranges : constant Range_Array (1 .. 6) := [Ps, Ps, Nn, Nn, Nn, Ps];

   Ranges_Cylinder_Thickness_Hoop : Range_Array renames Ranges_4;
   Ranges_Cylinder_Pressure_Hoop : Range_Array renames Ranges_4;
   Ranges_Cylinder_Thickness_Axial : Range_Array renames Ranges_4;
   Ranges_Cylinder_Pressure_Axial : Range_Array renames Ranges_4;
   Ranges_Sphere_Thickness : Range_Array renames Ranges_4;
   Ranges_Sphere_Pressure : Range_Array renames Ranges_4;
   Ranges_Ellipsoidal_Head_Thickness : Range_Array renames Ranges_5;
   Ranges_Ellipsoidal_Head_Pressure : Range_Array renames Ranges_5;
   Ranges_Conical_Shell_Thickness : Range_Array renames Ranges_Cone;
   Ranges_Conical_Shell_Pressure : Range_Array renames Ranges_Cone;
   Ranges_Flat_Circular_Cover_Thickness : Range_Array renames Ranges_Cover;
   Ranges_Flat_Circular_Cover_Pressure : Range_Array renames Ranges_Cover;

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

   ---------------------------------------------------------------------------
   --  The calls (plain, _U, _Propagate)

   function Cylinder_Thickness_Hoop (P, R, S, E : Real) return Real_Result is
     (Plain (Ev_Cyl_Hoop_T'Access, (P, R, S, E)));

   function Cylinder_Thickness_Hoop_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Cyl_Hoop_T'Access, Names_PRSE, Ranges_Cylinder_Thickness_Hoop, Values, Std_Devs, Correlation));

   function Cylinder_Thickness_Hoop_U (P, R, S, E : Measured) return Uncertain_Result is
     (To_U (Cylinder_Thickness_Hoop_Propagate ((P.Value, R.Value, S.Value, E.Value), (P.Std_Dev, R.Std_Dev, S.Std_Dev, E.Std_Dev))));

   function Cylinder_Pressure_Hoop (T, R, S, E : Real) return Real_Result is
     (Plain (Ev_Cyl_Hoop_P'Access, (T, R, S, E)));

   function Cylinder_Pressure_Hoop_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Cyl_Hoop_P'Access, Names_TRSE, Ranges_Cylinder_Pressure_Hoop, Values, Std_Devs, Correlation));

   function Cylinder_Pressure_Hoop_U (T, R, S, E : Measured) return Uncertain_Result is
     (To_U (Cylinder_Pressure_Hoop_Propagate ((T.Value, R.Value, S.Value, E.Value), (T.Std_Dev, R.Std_Dev, S.Std_Dev, E.Std_Dev))));

   function Cylinder_Thickness_Axial (P, R, S, E : Real) return Real_Result is
     (Plain (Ev_Cyl_Axial_T'Access, (P, R, S, E)));

   function Cylinder_Thickness_Axial_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Cyl_Axial_T'Access, Names_PRSE, Ranges_Cylinder_Thickness_Axial, Values, Std_Devs, Correlation));

   function Cylinder_Thickness_Axial_U (P, R, S, E : Measured) return Uncertain_Result is
     (To_U (Cylinder_Thickness_Axial_Propagate ((P.Value, R.Value, S.Value, E.Value), (P.Std_Dev, R.Std_Dev, S.Std_Dev, E.Std_Dev))));

   function Cylinder_Pressure_Axial (T, R, S, E : Real) return Real_Result is
     (Plain (Ev_Cyl_Axial_P'Access, (T, R, S, E)));

   function Cylinder_Pressure_Axial_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Cyl_Axial_P'Access, Names_TRSE, Ranges_Cylinder_Pressure_Axial, Values, Std_Devs, Correlation));

   function Cylinder_Pressure_Axial_U (T, R, S, E : Measured) return Uncertain_Result is
     (To_U (Cylinder_Pressure_Axial_Propagate ((T.Value, R.Value, S.Value, E.Value), (T.Std_Dev, R.Std_Dev, S.Std_Dev, E.Std_Dev))));

   function Sphere_Thickness (P, R, S, E : Real) return Real_Result is
     (Plain (Ev_Sphere_T'Access, (P, R, S, E)));

   function Sphere_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Sphere_T'Access, Names_PRSE, Ranges_Sphere_Thickness, Values, Std_Devs, Correlation));

   function Sphere_Thickness_U (P, R, S, E : Measured) return Uncertain_Result is
     (To_U (Sphere_Thickness_Propagate ((P.Value, R.Value, S.Value, E.Value), (P.Std_Dev, R.Std_Dev, S.Std_Dev, E.Std_Dev))));

   function Sphere_Pressure (T, R, S, E : Real) return Real_Result is
     (Plain (Ev_Sphere_P'Access, (T, R, S, E)));

   function Sphere_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Sphere_P'Access, Names_TRSE, Ranges_Sphere_Pressure, Values, Std_Devs, Correlation));

   function Sphere_Pressure_U (T, R, S, E : Measured) return Uncertain_Result is
     (To_U (Sphere_Pressure_Propagate ((T.Value, R.Value, S.Value, E.Value), (T.Std_Dev, R.Std_Dev, S.Std_Dev, E.Std_Dev))));

   function Ellipsoidal_Head_Thickness (P, A, B, S, E : Real) return Real_Result is
     (Plain (Ev_Ell_T'Access, (P, A, B, S, E)));

   function Ellipsoidal_Head_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Ell_T'Access, Names_PABSE, Ranges_Ellipsoidal_Head_Thickness, Values, Std_Devs, Correlation));

   function Ellipsoidal_Head_Thickness_U (P, A, B, S, E : Measured) return Uncertain_Result is
     (To_U (Ellipsoidal_Head_Thickness_Propagate ((P.Value, A.Value, B.Value, S.Value, E.Value), (P.Std_Dev, A.Std_Dev, B.Std_Dev, S.Std_Dev, E.Std_Dev))));

   function Ellipsoidal_Head_Pressure (T, A, B, S, E : Real) return Real_Result is
     (Plain (Ev_Ell_P'Access, (T, A, B, S, E)));

   function Ellipsoidal_Head_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Ell_P'Access, Names_TABSE, Ranges_Ellipsoidal_Head_Pressure, Values, Std_Devs, Correlation));

   function Ellipsoidal_Head_Pressure_U (T, A, B, S, E : Measured) return Uncertain_Result is
     (To_U (Ellipsoidal_Head_Pressure_Propagate ((T.Value, A.Value, B.Value, S.Value, E.Value), (T.Std_Dev, A.Std_Dev, B.Std_Dev, S.Std_Dev, E.Std_Dev))));

   function Conical_Shell_Thickness (P, R, S, E, Alpha : Real) return Real_Result is
     (Plain (Ev_Cone_T'Access, (P, R, S, E, Alpha)));

   function Conical_Shell_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Cone_T'Access, Names_PRSEA, Ranges_Conical_Shell_Thickness, Values, Std_Devs, Correlation));

   function Conical_Shell_Thickness_U (P, R, S, E, Alpha : Measured) return Uncertain_Result is
     (To_U (Conical_Shell_Thickness_Propagate ((P.Value, R.Value, S.Value, E.Value, Alpha.Value), (P.Std_Dev, R.Std_Dev, S.Std_Dev, E.Std_Dev, Alpha.Std_Dev))));

   function Conical_Shell_Pressure (T, R, S, E, Alpha : Real) return Real_Result is
     (Plain (Ev_Cone_P'Access, (T, R, S, E, Alpha)));

   function Conical_Shell_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Cone_P'Access, Names_TRSEA, Ranges_Conical_Shell_Pressure, Values, Std_Devs, Correlation));

   function Conical_Shell_Pressure_U (T, R, S, E, Alpha : Measured) return Uncertain_Result is
     (To_U (Conical_Shell_Pressure_Propagate ((T.Value, R.Value, S.Value, E.Value, Alpha.Value), (T.Std_Dev, R.Std_Dev, S.Std_Dev, E.Std_Dev, Alpha.Std_Dev))));

   function Flat_Circular_Cover_Thickness (P, A, S, E, Nu : Real; Edge : Cover_Edge) return Real_Result is
     (Plain (Cover_Eval_T (Edge), (P, A, S, E, Nu)));

   function Flat_Circular_Cover_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Edge : Cover_Edge; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Cover_Eval_T (Edge), Names_PASEN, Ranges_Flat_Circular_Cover_Thickness, Values, Std_Devs, Correlation));

   function Flat_Circular_Cover_Thickness_U (P, A, S, E, Nu : Measured; Edge : Cover_Edge) return Uncertain_Result is
     (To_U (Flat_Circular_Cover_Thickness_Propagate ((P.Value, A.Value, S.Value, E.Value, Nu.Value), (P.Std_Dev, A.Std_Dev, S.Std_Dev, E.Std_Dev, Nu.Std_Dev), Edge)));

   function Flat_Circular_Cover_Pressure (T, A, S, E, Nu : Real; Edge : Cover_Edge) return Real_Result is
     (Plain (Cover_Eval_P (Edge), (T, A, S, E, Nu)));

   function Flat_Circular_Cover_Pressure_Propagate
     (Values, Std_Devs : Real_Array; Edge : Cover_Edge; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Cover_Eval_P (Edge), Names_TASEN, Ranges_Flat_Circular_Cover_Pressure, Values, Std_Devs, Correlation));

   function Flat_Circular_Cover_Pressure_U (T, A, S, E, Nu : Measured; Edge : Cover_Edge) return Uncertain_Result is
     (To_U (Flat_Circular_Cover_Pressure_Propagate ((T.Value, A.Value, S.Value, E.Value, Nu.Value), (T.Std_Dev, A.Std_Dev, S.Std_Dev, E.Std_Dev, Nu.Std_Dev), Edge)));

   function Ellipsoidal_Head_Stresses (P, A, B, T : Real) return Head_Stresses_Result is
      Ev : constant Evaluation := Ev_Ell_Stress ((P, A, B, T));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Crown => Ev.V (1), Equator_Meridian => Ev.V (2), Equator_Hoop => Ev.V (3));
   end Ellipsoidal_Head_Stresses;

   function Ellipsoidal_Head_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (Stress_Names, Stress_Names_Ranges, Values, Std_Devs, Correlation, Ev_Ell_Stress'Access));

   function Ellipsoidal_Head_Stresses_U (P, A, B, T : Measured) return Propagated_Set is
     (Ellipsoidal_Head_Stresses_Propagate ((P.Value, A.Value, B.Value, T.Value), (P.Std_Dev, A.Std_Dev, B.Std_Dev, T.Std_Dev)));

   function Conical_Shell_Stresses (P, R, T, Alpha : Real) return Cone_Stresses_Result is
      Ev : constant Evaluation := Ev_Cone_Stress ((P, R, T, Alpha));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Hoop => Ev.V (1), Meridian => Ev.V (2));
   end Conical_Shell_Stresses;

   function Conical_Shell_Stresses_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (Cone_Names, Cone_Names_Ranges, Values, Std_Devs, Correlation, Ev_Cone_Stress'Access));

   function Conical_Shell_Stresses_U (P, R, T, Alpha : Measured) return Propagated_Set is
     (Conical_Shell_Stresses_Propagate ((P.Value, R.Value, T.Value, Alpha.Value), (P.Std_Dev, R.Std_Dev, T.Std_Dev, Alpha.Std_Dev)));

   function Opening_Area_Balance (D, T_R, T, Width, T_N, T_RN, Height, Extra : Real) return Opening_Result is
      Ev : constant Evaluation := Ev_Opening ((D, T_R, T, Width, T_N, T_RN, Height, Extra));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Removed => Ev.V (1), Shell => Ev.V (2), Nozzle => Ev.V (3), Extra => Ev.V (4), Spare => Ev.V (5), Difference => Ev.V (6));
   end Opening_Area_Balance;

   function Opening_Area_Balance_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (Opening_Names, Opening_Names_Ranges, Values, Std_Devs, Correlation, Ev_Opening'Access));

   function Opening_Area_Balance_U (D, T_R, T, Width, T_N, T_RN, Height, Extra : Measured) return Propagated_Set is
     (Opening_Area_Balance_Propagate ((D.Value, T_R.Value, T.Value, Width.Value, T_N.Value, T_RN.Value, Height.Value, Extra.Value), (D.Std_Dev, T_R.Std_Dev, T.Std_Dev, Width.Std_Dev, T_N.Std_Dev, T_RN.Std_Dev, Height.Std_Dev, Extra.Std_Dev)));

   function Flange_Bolt_Loads (G, B, P, Gasket_Stress_Operation, Gasket_Stress_Seating, Bolt_Stress : Real) return Bolt_Result is
      Ev : constant Evaluation := Ev_Bolts ((G, B, P, Gasket_Stress_Operation, Gasket_Stress_Seating, Bolt_Stress));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Operating => Ev.V (1), Seating => Ev.V (2), Governing => Ev.V (3), Bolt_Area => Ev.V (4));
   end Flange_Bolt_Loads;

   function Flange_Bolt_Loads_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (Bolt_Names, Bolt_Names_Ranges, Values, Std_Devs, Correlation, Ev_Bolts'Access));

   function Flange_Bolt_Loads_U (G, B, P, Gasket_Stress_Operation, Gasket_Stress_Seating, Bolt_Stress : Measured) return Propagated_Set is
     (Flange_Bolt_Loads_Propagate ((G.Value, B.Value, P.Value, Gasket_Stress_Operation.Value, Gasket_Stress_Seating.Value, Bolt_Stress.Value), (G.Std_Dev, B.Std_Dev, P.Std_Dev, Gasket_Stress_Operation.Std_Dev, Gasket_Stress_Seating.Std_Dev, Bolt_Stress.Std_Dev)));

end Ricemath_Pressure.Thickness;
