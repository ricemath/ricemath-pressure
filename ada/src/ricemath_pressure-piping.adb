with Ada.Numerics;
with Ada.Numerics.Long_Elementary_Functions; use Ada.Numerics.Long_Elementary_Functions;
with Ricemath_Pressure.Engine; use Ricemath_Pressure.Engine;
with Ricemath_Pressure.Forms; use Ricemath_Pressure.Forms;

package body Ricemath_Pressure.Piping is

   Pi : constant Real := Ada.Numerics.Pi;

   Fraction : constant Range_Pair := (Low => 0.0, High => 1.0);

   --  Why a value is not available at a zero square root (the words of the Rust library).
   Zero_Root : constant String := "the derivative of a square root or an absolute value at 0 is not finite";

   type Kind is (Positive_Kind, Nonneg_Kind, Finite_Kind);

   function Check (X : Real; How : Kind; Argument : String) return Outcome is
     (if not Is_Finite (X) then Failure (Out_Of_Range, Argument)
      elsif How = Positive_Kind and then not (X > 0.0) then Failure (Out_Of_Range, Argument)
      elsif How = Nonneg_Kind and then X < 0.0 then Failure (Out_Of_Range, Argument)
      else Success);

   --  The first failure of a chain of checks.
   function Then_Check (Before : Outcome; X : Real; How : Kind; Argument : String) return Outcome is
     (if Before.Status /= Ok then Before else Check (X, How, Argument));

   function Wrong_Length (V : Real_Array; N : Natural) return Boolean is (V'Length /= N);

   function Bad_Values (N, M : Natural) return Evaluation is
     (Failed (Failure (Out_Of_Range, "values"), N, M));

   ---------------------------------------------------------------------------
   --  Wall thickness

   function Check_Pds (P_First : Real; D, S : Real; First : String) return Outcome is
     (Then_Check (Then_Check (Check (P_First, Nonneg_Kind, First), D, Positive_Kind, "d_o"),
                  S, Positive_Kind, "s"));

   function Ev_Thickness (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 3) then
         return Bad_Values (3, 1);
      end if;
      declare
         P : constant Real := V (1);
         D : constant Real := V (2);
         S : constant Real := V (3);
         C : Outcome := Check_Pds (P, D, S, "p");
      begin
         if C.Status = Ok and then P >= S then
            C := Failure (Out_Of_Range, "p");
         end if;
         if C.Status /= Ok then
            return Failed (C, 3, 1);
         end if;
         declare
            R : constant Real := Sqrt ((S - P) / (S + P));
            Q : constant Real := (S + P) * (S + P) * R;
         begin
            --  1 - r = 2 p / ((s + p) (1 + r)) keeps the digits for a small p / s.
            return One_Output
              (D * P / ((S + P) * (1.0 + R)),
               (D * S / (2.0 * Q), (1.0 - R) / 2.0, -D * P / (2.0 * Q)), "p");
         end;
      end;
   end Ev_Thickness;

   function Ev_Simple (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 3) then
         return Bad_Values (3, 1);
      end if;
      declare
         P : constant Real := V (1);
         D : constant Real := V (2);
         S : constant Real := V (3);
         C : constant Outcome := Check_Pds (P, D, S, "p");
      begin
         if C.Status /= Ok then
            return Failed (C, 3, 1);
         end if;
         return One_Output
           (P * D / (2.0 * S), (D / (2.0 * S), P / (2.0 * S), -P * D / (2.0 * S * S)), "p");
      end;
   end Ev_Simple;

   function Ev_Pressure (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 3) then
         return Bad_Values (3, 1);
      end if;
      declare
         T : constant Real := V (1);
         D : constant Real := V (2);
         S : constant Real := V (3);
         C : Outcome := Check_Pds (T, D, S, "t");
      begin
         if C.Status = Ok and then 2.0 * T >= D then
            C := Failure (Out_Of_Range, "t");
         end if;
         if C.Status /= Ok then
            return Failed (C, 3, 1);
         end if;
         declare
            U  : constant Real := 2.0 * T / D;
            X  : constant Real := 1.0 - U;
            Y  : constant Real := X * X;
            W  : constant Real := (1.0 + Y) * (1.0 + Y);
            Du : constant Real := 4.0 * S * X / W;
         begin
            return One_Output
              (S * U * (2.0 - U) / (1.0 + Y),
               (Du * 2.0 / D, -Du * 2.0 * T / (D * D), (1.0 - Y) / (1.0 + Y)), "t");
         end;
      end;
   end Ev_Pressure;

   function Ev_Allow (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 2) then
         return Bad_Values (2, 1);
      end if;
      declare
         C : constant Outcome :=
           Then_Check (Check (V (1), Nonneg_Kind, "t"), V (2), Nonneg_Kind, "c");
      begin
         if C.Status /= Ok then
            return Failed (C, 2, 1);
         end if;
         return One_Output (V (1) + V (2), (1.0, 1.0), "t");
      end;
   end Ev_Allow;

   function Ev_Order (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 2) then
         return Bad_Values (2, 1);
      end if;
      declare
         C : Outcome := Check (V (1), Nonneg_Kind, "t_m");
      begin
         if C.Status = Ok and then not (Is_Finite (V (2)) and then V (2) >= 0.0 and then V (2) < 1.0)
         then
            C := Failure (Out_Of_Range, "tol");
         end if;
         if C.Status /= Ok then
            return Failed (C, 2, 1);
         end if;
         declare
            K : constant Real := 1.0 - V (2);
         begin
            return One_Output (V (1) / K, (1.0 / K, V (1) / (K * K)), "t_m");
         end;
      end;
   end Ev_Order;

   ---------------------------------------------------------------------------
   --  Stress forms

   type Parts5 is record
      S    : Real := 0.0;
      G    : Real_Array (1 .. 5) := (others => 0.0);
      Zero : Boolean := False;
   end record;

   function Bend_Parts (M_In, M_Out, I_In, I_Out, Z : Real) return Parts5 is
      A   : constant Real := I_In * M_In;
      B   : constant Real := I_Out * M_Out;
      Rad : constant Real := Sqrt (A * A + B * B);
      R   : Parts5;
   begin
      if Rad = 0.0 then
         R.Zero := True;
         return R;
      end if;
      R.S := Rad / Z;
      R.G := (A * I_In / (Rad * Z), B * I_Out / (Rad * Z), A * M_In / (Rad * Z),
              B * M_Out / (Rad * Z), -R.S / Z);
      return R;
   end Bend_Parts;

   --  The five checks of the bending inputs, in order.
   function Bend_Outcome (M_In, M_Out, I_In, I_Out, Z : Real) return Outcome is
     (Then_Check
        (Then_Check
           (Then_Check
              (Then_Check (Check (M_In, Finite_Kind, "m_in"), M_Out, Finite_Kind, "m_out"),
               I_In, Nonneg_Kind, "i_in"),
            I_Out, Nonneg_Kind, "i_out"),
         Z, Positive_Kind, "z"));

   function Ev_Bend (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 5) then
         return Bad_Values (5, 1);
      end if;
      declare
         C : constant Outcome := Bend_Outcome (V (1), V (2), V (3), V (4), V (5));
      begin
         if C.Status /= Ok then
            return Failed (C, 5, 1);
         end if;
         declare
            P : constant Parts5 := Bend_Parts (V (1), V (2), V (3), V (4), V (5));
            E : Evaluation := One_Output (P.S, P.G, "m_in");
         begin
            if P.Zero then
               E.Not_Available (1) := True;
               E.Unavail_Reason (1) := Name (Zero_Root);
            end if;
            return E;
         end;
      end;
   end Ev_Bend;

   function Ev_Torsion (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 2) then
         return Bad_Values (2, 1);
      end if;
      declare
         C : constant Outcome :=
           Then_Check (Check (V (1), Finite_Kind, "m_t"), V (2), Positive_Kind, "z");
      begin
         if C.Status /= Ok then
            return Failed (C, 2, 1);
         end if;
         return One_Output
           (V (1) / (2.0 * V (2)), (1.0 / (2.0 * V (2)), -V (1) / (2.0 * V (2) * V (2))), "m_t");
      end;
   end Ev_Torsion;

   type Parts3 is record
      Rad  : Real := 0.0;
      G    : Real_Array (1 .. 3) := (others => 0.0);
      Zero : Boolean := False;
   end record;

   function Comb_Parts (S_A, S_B, S_T : Real) return Parts3 is
      U   : constant Real := abs S_A + S_B;
      Rad : constant Real := Sqrt (U * U + 4.0 * S_T * S_T);
      R   : Parts3;
   begin
      if Rad = 0.0 then
         R.Zero := True;
         return R;
      end if;
      R.Rad := Rad;
      R.G := ((if S_A < 0.0 then -1.0 else 1.0) * U / Rad, U / Rad, 4.0 * S_T / Rad);
      R.Zero := S_A = 0.0;
      return R;
   end Comb_Parts;

   function Ev_Disp (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 3) then
         return Bad_Values (3, 1);
      end if;
      declare
         C : constant Outcome :=
           Then_Check (Then_Check (Check (V (1), Finite_Kind, "s_a"), V (2), Nonneg_Kind, "s_b"),
                       V (3), Finite_Kind, "s_t");
      begin
         if C.Status /= Ok then
            return Failed (C, 3, 1);
         end if;
         declare
            P : constant Parts3 := Comb_Parts (V (1), V (2), V (3));
            E : Evaluation := One_Output (P.Rad, P.G, "s_a");
         begin
            if P.Zero then
               E.Not_Available (1) := True;
               E.Unavail_Reason (1) := Name (Zero_Root);
            end if;
            return E;
         end;
      end;
   end Ev_Disp;

   function Ev_Sustained (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 11) then
         return Bad_Values (11, 1);
      end if;
      declare
         P    : constant Real := V (1);
         D    : constant Real := V (2);
         T    : constant Real := V (3);
         Fa   : constant Real := V (4);
         Mi   : constant Real := V (5);
         Mo   : constant Real := V (6);
         Mt   : constant Real := V (7);
         Ii   : constant Real := V (8);
         Io   : constant Real := V (9);
         Area : constant Real := V (10);
         Z    : constant Real := V (11);
         C    : Outcome := Check (P, Nonneg_Kind, "p");
      begin
         C := Then_Check (C, D, Positive_Kind, "d");
         C := Then_Check (C, T, Positive_Kind, "t");
         C := Then_Check (C, Fa, Finite_Kind, "f_axial");
         if C.Status = Ok then
            C := Bend_Outcome (Mi, Mo, Ii, Io, Z);
         end if;
         C := Then_Check (C, Mt, Finite_Kind, "m_t");
         C := Then_Check (C, Area, Positive_Kind, "area");
         if C.Status = Ok and then 2.0 * T >= D then
            C := Failure (Out_Of_Range, "t");
         end if;
         if C.Status /= Ok then
            return Failed (C, 11, 1);
         end if;
         declare
            Di  : constant Real := D - 2.0 * T;
            Sa  : constant Real := (Fa + P * Pi * Di * Di / 4.0) / Area;
            B   : constant Parts5 := Bend_Parts (Mi, Mo, Ii, Io, Z);
            St  : constant Real := Mt / (2.0 * Z);
            Cp  : constant Parts3 := Comb_Parts (Sa, B.S, St);
            Dsa : constant Real_Array (1 .. 4) :=
              (Pi * Di * Di / (4.0 * Area), P * Pi * Di / (2.0 * Area), -P * Pi * Di / Area,
               1.0 / Area);
            G   : Real_Array (1 .. 11);
            E   : Evaluation;
         begin
            G (1) := Cp.G (1) * Dsa (1);
            G (2) := Cp.G (1) * Dsa (2);
            G (3) := Cp.G (1) * Dsa (3);
            G (4) := Cp.G (1) * Dsa (4);
            G (5) := Cp.G (2) * B.G (1);
            G (6) := Cp.G (2) * B.G (2);
            G (7) := Cp.G (3) / (2.0 * Z);
            G (8) := Cp.G (2) * B.G (3);
            G (9) := Cp.G (2) * B.G (4);
            G (10) := -Cp.G (1) * Sa / Area;
            G (11) := Cp.G (2) * B.G (5) - Cp.G (3) * St / Z;
            E := One_Output (Cp.Rad, G, "p");
            if Cp.Zero or else B.Zero then
               E.Not_Available (1) := True;
               E.Unavail_Reason (1) := Name (Zero_Root);
            end if;
            return E;
         end;
      end;
   end Ev_Sustained;

   function Ev_Check (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 2) then
         return Bad_Values (2, 2);
      end if;
      declare
         C : constant Outcome :=
           Then_Check (Check (V (1), Nonneg_Kind, "s_l"), V (2), Positive_Kind, "s_h");
         E : Evaluation;
      begin
         if C.Status /= Ok then
            return Failed (C, 2, 2);
         end if;
         E.N := 2;
         E.M := 2;
         E.V (1) := V (1) / V (2);
         E.V (2) := V (2) - V (1);
         E.G (1, 1) := 1.0 / V (2);
         E.G (1, 2) := -V (1) / (V (2) * V (2));
         E.G (2, 1) := -1.0;
         E.G (2, 2) := 1.0;
         return Finite_Or_Error (E, "s_l");
      end;
   end Ev_Check;

   ---------------------------------------------------------------------------
   --  Saddles

   function Ev_Moments (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 5) then
         return Bad_Values (5, 2);
      end if;
      declare
         Q : constant Real := V (1);
         L : constant Real := V (2);
         R : constant Real := V (3);
         H : constant Real := V (4);
         A : constant Real := V (5);
         C : Outcome := Check (Q, Nonneg_Kind, "q");
      begin
         C := Then_Check (C, L, Positive_Kind, "l");
         C := Then_Check (C, R, Nonneg_Kind, "r");
         C := Then_Check (C, H, Nonneg_Kind, "h");
         C := Then_Check (C, A, Nonneg_Kind, "a");
         if C.Status = Ok and then 2.0 * A > L then
            C := Failure (Out_Of_Range, "a");
         end if;
         if C.Status /= Ok then
            return Failed (C, 5, 2);
         end if;
         declare
            W   : constant Real := R * R - H * H;
            Dd  : constant Real := 1.0 + 4.0 * H / (3.0 * L);
            Dl  : constant Real := -4.0 * H / (3.0 * L * L);
            Dh  : constant Real := 4.0 / (3.0 * L);
            N2  : constant Real := L + 2.0 * W / L;
            G   : constant Real := A - A * A / L + W / (2.0 * L);
            Dd2 : constant Real := Dd * Dd;
            E   : Evaluation;
         begin
            E.N := 5;
            E.M := 2;
            E.V (1) := Q * N2 / (4.0 * Dd) - Q * A;
            E.V (2) := Q * (G / Dd - A);
            E.G (1, 1) := N2 / (4.0 * Dd) - A;
            E.G (1, 2) := Q * ((1.0 - 2.0 * W / (L * L)) / (4.0 * Dd) - N2 * Dl / (4.0 * Dd2));
            E.G (1, 3) := Q * (4.0 * R / L) / (4.0 * Dd);
            E.G (1, 4) := Q * ((-4.0 * H / L) / (4.0 * Dd) - N2 * Dh / (4.0 * Dd2));
            E.G (1, 5) := -Q;
            E.G (2, 1) := G / Dd - A;
            E.G (2, 2) := Q * ((A * A / (L * L) - W / (2.0 * L * L)) / Dd - G * Dl / Dd2);
            E.G (2, 3) := Q * R / (L * Dd);
            E.G (2, 4) := Q * (-H / (L * Dd) - G * Dh / Dd2);
            E.G (2, 5) := Q * ((1.0 - 2.0 * A / L) / Dd - 1.0);
            return Finite_Or_Error (E, "q");
         end;
      end;
   end Ev_Moments;

   function Ev_Long (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 4) then
         return Bad_Values (4, 1);
      end if;
      declare
         M : constant Real := V (1);
         R : constant Real := V (2);
         T : constant Real := V (3);
         K : constant Real := V (4);
         C : Outcome := Check (M, Finite_Kind, "m");
      begin
         C := Then_Check (C, R, Positive_Kind, "r");
         C := Then_Check (C, T, Positive_Kind, "t");
         C := Then_Check (C, K, Positive_Kind, "k1");
         if C.Status /= Ok then
            return Failed (C, 4, 1);
         end if;
         declare
            S : constant Real := M / (K * Pi * R * R * T);
         begin
            return One_Output (S, (1.0 / (K * Pi * R * R * T), -2.0 * S / R, -S / T, -S / K), "m");
         end;
      end;
   end Ev_Long;

   function Ev_Shear (V : Real_Array) return Evaluation is
   begin
      if Wrong_Length (V, 3) then
         return Bad_Values (3, 1);
      end if;
      declare
         F : constant Real := V (1);
         R : constant Real := V (2);
         T : constant Real := V (3);
         C : Outcome := Check (F, Finite_Kind, "v");
      begin
         C := Then_Check (C, R, Positive_Kind, "r");
         C := Then_Check (C, T, Positive_Kind, "t");
         if C.Status /= Ok then
            return Failed (C, 3, 1);
         end if;
         declare
            S : constant Real := F / (Pi * R * T);
         begin
            return One_Output (S, (1.0 / (Pi * R * T), -S / R, -S / T), "v");
         end;
      end;
   end Ev_Shear;

   ---------------------------------------------------------------------------
   --  Names and ranges of the inputs

   Any : constant Range_Pair := Any_Value;
   Pos : constant Range_Pair := Positive_Value;

   N_Pds   : constant Name_Array (1 .. 3) := (Name ("p"), Name ("d_o"), Name ("s"));
   N_Tds   : constant Name_Array (1 .. 3) := (Name ("t"), Name ("d_o"), Name ("s"));
   R_Pds   : constant Range_Array (1 .. 3) := (Pos, Pos, Pos);
   N_Allow : constant Name_Array (1 .. 2) := (Name ("t"), Name ("c"));
   R_Allow : constant Range_Array (1 .. 2) := (Pos, Pos);
   N_Order : constant Name_Array (1 .. 2) := (Name ("t_m"), Name ("tol"));
   R_Order : constant Range_Array (1 .. 2) := (Pos, Fraction);
   N_Bend  : constant Name_Array (1 .. 5) :=
     (Name ("m_in"), Name ("m_out"), Name ("i_in"), Name ("i_out"), Name ("z"));
   R_Bend  : constant Range_Array (1 .. 5) := (Any, Any, Pos, Pos, Pos);
   N_Tors  : constant Name_Array (1 .. 2) := (Name ("m_t"), Name ("z"));
   R_Tors  : constant Range_Array (1 .. 2) := (Any, Pos);
   N_Disp  : constant Name_Array (1 .. 3) := (Name ("s_a"), Name ("s_b"), Name ("s_t"));
   R_Disp  : constant Range_Array (1 .. 3) := (Any, Pos, Any);
   N_Sust  : constant Name_Array (1 .. 11) :=
     (Name ("p"), Name ("d"), Name ("t"), Name ("f_axial"), Name ("m_in"), Name ("m_out"),
      Name ("m_t"), Name ("i_in"), Name ("i_out"), Name ("area"), Name ("z"));
   R_Sust  : constant Range_Array (1 .. 11) :=
     (Pos, Pos, Pos, Any, Any, Any, Any, Pos, Pos, Pos, Pos);
   N_Check : constant Name_Array (1 .. 2) := (Name ("s_l"), Name ("s_h"));
   R_Check : constant Range_Array (1 .. 2) := (Pos, Pos);
   N_Mom   : constant Name_Array (1 .. 5) :=
     (Name ("q"), Name ("l"), Name ("r"), Name ("h"), Name ("a"));
   R_Mom   : constant Range_Array (1 .. 5) := (Pos, Pos, Pos, Pos, Pos);
   N_Long  : constant Name_Array (1 .. 4) := (Name ("m"), Name ("r"), Name ("t"), Name ("k1"));
   R_Long  : constant Range_Array (1 .. 4) := (Any, Pos, Pos, Pos);
   N_Shear : constant Name_Array (1 .. 3) := (Name ("v"), Name ("r"), Name ("t"));
   R_Shear : constant Range_Array (1 .. 3) := (Any, Pos, Pos);

   ---------------------------------------------------------------------------
   --  The calls

   function Pipe_Pressure_Thickness (P, D_O, S : Real) return Real_Result is
     (Plain (Ev_Thickness'Access, (P, D_O, S)));
   function Pipe_Pressure_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Thickness'Access, N_Pds, R_Pds, Values, Std_Devs, Correlation));
   function Pipe_Pressure_Thickness_U (P, D_O, S : Measured) return Uncertain_Result is
     (To_U (Pipe_Pressure_Thickness_Propagate
              ((P.Value, D_O.Value, S.Value), (P.Std_Dev, D_O.Std_Dev, S.Std_Dev))));

   function Pipe_Pressure_Thickness_Simple (P, D_O, S : Real) return Real_Result is
     (Plain (Ev_Simple'Access, (P, D_O, S)));
   function Pipe_Pressure_Thickness_Simple_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Simple'Access, N_Pds, R_Pds, Values, Std_Devs, Correlation));
   function Pipe_Pressure_Thickness_Simple_U (P, D_O, S : Measured) return Uncertain_Result is
     (To_U (Pipe_Pressure_Thickness_Simple_Propagate
              ((P.Value, D_O.Value, S.Value), (P.Std_Dev, D_O.Std_Dev, S.Std_Dev))));

   function Pipe_Pressure_From_Thickness (T, D_O, S : Real) return Real_Result is
     (Plain (Ev_Pressure'Access, (T, D_O, S)));
   function Pipe_Pressure_From_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Pressure'Access, N_Tds, R_Pds, Values, Std_Devs, Correlation));
   function Pipe_Pressure_From_Thickness_U (T, D_O, S : Measured) return Uncertain_Result is
     (To_U (Pipe_Pressure_From_Thickness_Propagate
              ((T.Value, D_O.Value, S.Value), (T.Std_Dev, D_O.Std_Dev, S.Std_Dev))));

   function Pipe_Thickness_With_Allowances (T, C : Real) return Real_Result is
     (Plain (Ev_Allow'Access, (T, C)));
   function Pipe_Thickness_With_Allowances_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Allow'Access, N_Allow, R_Allow, Values, Std_Devs, Correlation));
   function Pipe_Thickness_With_Allowances_U (T, C : Measured) return Uncertain_Result is
     (To_U (Pipe_Thickness_With_Allowances_Propagate
              ((T.Value, C.Value), (T.Std_Dev, C.Std_Dev))));

   function Pipe_Order_Thickness (T_M, Tol : Real) return Real_Result is
     (Plain (Ev_Order'Access, (T_M, Tol)));
   function Pipe_Order_Thickness_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Order'Access, N_Order, R_Order, Values, Std_Devs, Correlation));
   function Pipe_Order_Thickness_U (T_M, Tol : Measured) return Uncertain_Result is
     (To_U (Pipe_Order_Thickness_Propagate
              ((T_M.Value, Tol.Value), (T_M.Std_Dev, Tol.Std_Dev))));

   function Pipe_Bending_Stress (M_In, M_Out, I_In, I_Out, Z : Real) return Real_Result is
     (Plain (Ev_Bend'Access, (M_In, M_Out, I_In, I_Out, Z)));
   function Pipe_Bending_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Bend'Access, N_Bend, R_Bend, Values, Std_Devs, Correlation));
   function Pipe_Bending_Stress_U (M_In, M_Out, I_In, I_Out, Z : Measured) return Uncertain_Result is
     (To_U (Pipe_Bending_Stress_Propagate
              ((M_In.Value, M_Out.Value, I_In.Value, I_Out.Value, Z.Value),
               (M_In.Std_Dev, M_Out.Std_Dev, I_In.Std_Dev, I_Out.Std_Dev, Z.Std_Dev))));

   function Pipe_Torsion_Stress (M_T, Z : Real) return Real_Result is
     (Plain (Ev_Torsion'Access, (M_T, Z)));
   function Pipe_Torsion_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Torsion'Access, N_Tors, R_Tors, Values, Std_Devs, Correlation));
   function Pipe_Torsion_Stress_U (M_T, Z : Measured) return Uncertain_Result is
     (To_U (Pipe_Torsion_Stress_Propagate ((M_T.Value, Z.Value), (M_T.Std_Dev, Z.Std_Dev))));

   function Pipe_Displacement_Stress (S_A, S_B, S_T : Real) return Real_Result is
     (Plain (Ev_Disp'Access, (S_A, S_B, S_T)));
   function Pipe_Displacement_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Disp'Access, N_Disp, R_Disp, Values, Std_Devs, Correlation));
   function Pipe_Displacement_Stress_U (S_A, S_B, S_T : Measured) return Uncertain_Result is
     (To_U (Pipe_Displacement_Stress_Propagate
              ((S_A.Value, S_B.Value, S_T.Value), (S_A.Std_Dev, S_B.Std_Dev, S_T.Std_Dev))));

   function Pipe_Sustained_Stress
     (P, D, T, F_Axial, M_In, M_Out, M_T, I_In, I_Out, Area, Z : Real) return Real_Result is
     (Plain (Ev_Sustained'Access, (P, D, T, F_Axial, M_In, M_Out, M_T, I_In, I_Out, Area, Z)));
   function Pipe_Sustained_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Sustained'Access, N_Sust, R_Sust, Values, Std_Devs, Correlation));
   function Pipe_Sustained_Stress_U
     (P, D, T, F_Axial, M_In, M_Out, M_T, I_In, I_Out, Area, Z : Measured)
      return Uncertain_Result is
     (To_U (Pipe_Sustained_Stress_Propagate
              ((P.Value, D.Value, T.Value, F_Axial.Value, M_In.Value, M_Out.Value, M_T.Value,
                I_In.Value, I_Out.Value, Area.Value, Z.Value),
               (P.Std_Dev, D.Std_Dev, T.Std_Dev, F_Axial.Std_Dev, M_In.Std_Dev, M_Out.Std_Dev,
                M_T.Std_Dev, I_In.Std_Dev, I_Out.Std_Dev, Area.Std_Dev, Z.Std_Dev))));

   function Pipe_Sustained_Check (S_L, S_H : Real) return Check_Result is
      E : constant Evaluation := Ev_Check ((S_L, S_H));
   begin
      if E.Status.Status /= Ok then
         return (Status => E.Status, others => <>);
      end if;
      return (Status => Success, Ratio => E.V (1), Margin => E.V (2));
   end Pipe_Sustained_Check;
   function Pipe_Sustained_Check_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (N_Check, R_Check, Values, Std_Devs, Correlation, Ev_Check'Access));
   function Pipe_Sustained_Check_U (S_L, S_H : Measured) return Propagated_Set is
     (Pipe_Sustained_Check_Propagate ((S_L.Value, S_H.Value), (S_L.Std_Dev, S_H.Std_Dev)));

   function Saddle_Bending_Moments (Q, L, R, H, A : Real) return Moments_Result is
      E : constant Evaluation := Ev_Moments ((Q, L, R, H, A));
   begin
      if E.Status.Status /= Ok then
         return (Status => E.Status, others => <>);
      end if;
      return (Status => Success, Midspan => E.V (1), Saddle => E.V (2));
   end Saddle_Bending_Moments;
   function Saddle_Bending_Moments_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (N_Mom, R_Mom, Values, Std_Devs, Correlation, Ev_Moments'Access));
   function Saddle_Bending_Moments_U (Q, L, R, H, A : Measured) return Propagated_Set is
     (Saddle_Bending_Moments_Propagate
        ((Q.Value, L.Value, R.Value, H.Value, A.Value),
         (Q.Std_Dev, L.Std_Dev, R.Std_Dev, H.Std_Dev, A.Std_Dev)));

   function Saddle_Longitudinal_Stress (M, R, T, K1 : Real) return Real_Result is
     (Plain (Ev_Long'Access, (M, R, T, K1)));
   function Saddle_Longitudinal_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Long'Access, N_Long, R_Long, Values, Std_Devs, Correlation));
   function Saddle_Longitudinal_Stress_U (M, R, T, K1 : Measured) return Uncertain_Result is
     (To_U (Saddle_Longitudinal_Stress_Propagate
              ((M.Value, R.Value, T.Value, K1.Value),
               (M.Std_Dev, R.Std_Dev, T.Std_Dev, K1.Std_Dev))));

   function Saddle_Shear_Stress (V, R, T : Real) return Real_Result is
     (Plain (Ev_Shear'Access, (V, R, T)));
   function Saddle_Shear_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single (Ev_Shear'Access, N_Shear, R_Shear, Values, Std_Devs, Correlation));
   function Saddle_Shear_Stress_U (V, R, T : Measured) return Uncertain_Result is
     (To_U (Saddle_Shear_Stress_Propagate
              ((V.Value, R.Value, T.Value), (V.Std_Dev, R.Std_Dev, T.Std_Dev))));

end Ricemath_Pressure.Piping;
