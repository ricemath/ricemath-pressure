with Ada.Numerics.Long_Elementary_Functions; use Ada.Numerics.Long_Elementary_Functions;
with Ricemath_Pressure.Duals; use Ricemath_Pressure.Duals;
with Ricemath_Pressure.Engine; use Ricemath_Pressure.Engine;
with Ricemath_Pressure.External;
with Ricemath_Pressure.Forms; use Ricemath_Pressure.Forms;

package body Ricemath_Pressure.Limit is

   Offset      : constant Real := Real (45) / Real (100);   --  the printed offset of formula [9]
   Coefficient : constant Real := Real (242) / Real (100);  --  the printed coefficient
   Nu_Range    : constant Range_Pair := (Low => -1.0, High => 0.5);

   function K_Of (How : Criterion) return Real is
     (case How is
        when Tresca => Real (1) / Real (2),
        when Von_Mises_Closed_Ends => 1.0 / Sqrt (3.0));

   function Is_Pos (X : Real) return Boolean is (Is_Finite (X) and then X > 0.0);

   function Bad_Values (N, M : Natural) return Evaluation is
     (Failed (Failure (Out_Of_Range, "values"), N, M));

   function Dual_Output (X : Dual; N : Natural; Argument : String) return Evaluation is
      G : Real_Array (1 .. N);
   begin
      for I in 1 .. N loop
         G (I) := X.D (I);
      end loop;
      return One_Output (X.V, G, Argument);
   end Dual_Output;

   ---------------------------------------------------------------------------
   --  Largest unsupported length

   function Largest_Unsupported_Length (P, E, Nu, T, D, Design_Factor : Real) return Length_Result is
   begin
      if not Is_Pos (P) then
         return (Status => Failure (Out_Of_Range, "p"), others => <>);
      end if;
      if not Is_Pos (Design_Factor) then
         return (Status => Failure (Out_Of_Range, "design_factor"), others => <>);
      end if;
      declare
         A : constant Real_Result := External.External_Collapse_Long (E, Nu, T, D);
         Q : constant Real := P * Design_Factor;
      begin
         if A.Status.Status /= Ok then
            return (Status => A.Status, others => <>);
         end if;
         if A.Value >= Q then
            return (Status => Success, Kind => Any_Length, Length => 0.0);
         end if;
         declare
            X    : constant Real := T / D;
            S    : constant Real := 1.0 - Nu * Nu;
            Coef : constant Real := Coefficient * E * X * X * Sqrt (X) / (Sqrt (S) * Sqrt (Sqrt (S)));
            L    : constant Real := D * (Coef / Q + Offset * Sqrt (X));
         begin
            if not Is_Finite (L) then
               return (Status => Failure (Not_Finite, "p"), others => <>);
            end if;
            return (Status => Success, Kind => Length_Value, Length => L);
         end;
      end;
   end Largest_Unsupported_Length;

   ---------------------------------------------------------------------------
   --  Autofrettage pressure

   function Check_Radii (R_I, R_O, C : Real) return Outcome is
   begin
      if not Is_Pos (R_I) then
         return Failure (Out_Of_Range, "r_i");
      elsif not Is_Pos (R_O) then
         return Failure (Out_Of_Range, "r_o");
      elsif R_I >= R_O then
         return Failure (Out_Of_Range, "r_o");
      elsif not (Is_Finite (C) and then C >= R_I and then C <= R_O) then
         return Failure (Out_Of_Range, "c");
      end if;
      return Success;
   end Check_Radii;

   function Ev_Autofrettage (V : Real_Array; How : Criterion) return Evaluation is
   begin
      if V'Length /= 4 then
         return Bad_Values (4, 1);
      end if;
      declare
         C : Outcome := Check_Radii (V (1), V (2), V (3));
      begin
         if C.Status = Ok and then not Is_Pos (V (4)) then
            C := Failure (Out_Of_Range, "sy");
         end if;
         if C.Status /= Ok then
            return Failed (C, 4, 1);
         end if;
         declare
            Ri : constant Dual := Var (V (1), 1);
            Ro : constant Dual := Var (V (2), 2);
            Cc : constant Dual := Var (V (3), 3);
            Sy : constant Dual := Var (V (4), 4);
            P  : constant Dual :=
              K (K_Of (How)) * Sy * (K (1.0) - (Cc * Cc) / (Ro * Ro) + K (2.0) * Ln (Cc / Ri));
         begin
            return Dual_Output (P, 4, "c");
         end;
      end;
   end Ev_Autofrettage;

   function Ev_Aut_Tresca (V : Real_Array) return Evaluation is (Ev_Autofrettage (V, Tresca));
   function Ev_Aut_Mises (V : Real_Array) return Evaluation is
     (Ev_Autofrettage (V, Von_Mises_Closed_Ends));

   Names_Aut  : constant Name_Array (1 .. 4) :=
     (Name ("r_i"), Name ("r_o"), Name ("c"), Name ("sy"));
   Ranges_Aut : constant Range_Array (1 .. 4) := (others => Positive_Value);

   function Pick (How : Criterion; A, B : Evaluator) return Evaluator is
     (if How = Tresca then A else B);

   function Autofrettage_Pressure (R_I, R_O, C, Sy : Real; How : Criterion) return Real_Result is
     (Plain (Pick (How, Ev_Aut_Tresca'Access, Ev_Aut_Mises'Access), (R_I, R_O, C, Sy)));

   function Autofrettage_Pressure_Propagate
     (Values, Std_Devs : Real_Array; How : Criterion; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single
        (Pick (How, Ev_Aut_Tresca'Access, Ev_Aut_Mises'Access), Names_Aut, Ranges_Aut,
         Values, Std_Devs, Correlation));

   function Autofrettage_Pressure_U
     (R_I, R_O, C, Sy : Measured; How : Criterion) return Uncertain_Result is
     (To_U (Autofrettage_Pressure_Propagate
              ((R_I.Value, R_O.Value, C.Value, Sy.Value),
               (R_I.Std_Dev, R_O.Std_Dev, C.Std_Dev, Sy.Std_Dev), How)));

   ---------------------------------------------------------------------------
   --  Full yield pressure

   function Ev_Full (V : Real_Array; How : Criterion) return Evaluation is
   begin
      if V'Length /= 3 then
         return Bad_Values (3, 1);
      end if;
      declare
         C : Outcome := Success;
      begin
         if not Is_Pos (V (1)) then
            C := Failure (Out_Of_Range, "r_i");
         elsif not Is_Pos (V (2)) then
            C := Failure (Out_Of_Range, "r_o");
         elsif not Is_Pos (V (3)) then
            C := Failure (Out_Of_Range, "sy");
         elsif V (1) >= V (2) then
            C := Failure (Out_Of_Range, "r_o");
         end if;
         if C.Status /= Ok then
            return Failed (C, 3, 1);
         end if;
         return Dual_Output
           (K (2.0) * K (K_Of (How)) * Var (V (3), 3) * Ln (Var (V (2), 2) / Var (V (1), 1)),
            3, "r_o");
      end;
   end Ev_Full;

   function Ev_Full_Tresca (V : Real_Array) return Evaluation is (Ev_Full (V, Tresca));
   function Ev_Full_Mises (V : Real_Array) return Evaluation is
     (Ev_Full (V, Von_Mises_Closed_Ends));

   Names_Full  : constant Name_Array (1 .. 3) := (Name ("r_i"), Name ("r_o"), Name ("sy"));
   Ranges_Full : constant Range_Array (1 .. 3) := (others => Positive_Value);

   function Full_Yield_Pressure (R_I, R_O, Sy : Real; How : Criterion) return Real_Result is
     (Plain (Pick (How, Ev_Full_Tresca'Access, Ev_Full_Mises'Access), (R_I, R_O, Sy)));

   function Full_Yield_Pressure_Propagate
     (Values, Std_Devs : Real_Array; How : Criterion; Correlation : Matrix := No_Correlation)
      return Propagated_Result is
     (Propagate_Single
        (Pick (How, Ev_Full_Tresca'Access, Ev_Full_Mises'Access), Names_Full, Ranges_Full,
         Values, Std_Devs, Correlation));

   function Full_Yield_Pressure_U
     (R_I, R_O, Sy : Measured; How : Criterion) return Uncertain_Result is
     (To_U (Full_Yield_Pressure_Propagate
              ((R_I.Value, R_O.Value, Sy.Value), (R_I.Std_Dev, R_O.Std_Dev, Sy.Std_Dev), How)));

   ---------------------------------------------------------------------------
   --  Residual stresses

   function Ev_Residual (V : Real_Array; How : Criterion) return Evaluation is
   begin
      if V'Length /= 5 then
         return Bad_Values (5, 2);
      end if;
      declare
         C : Outcome := Check_Radii (V (1), V (2), V (3));
      begin
         if C.Status = Ok and then not Is_Pos (V (4)) then
            C := Failure (Out_Of_Range, "sy");
         end if;
         if C.Status = Ok
           and then not (Is_Finite (V (5)) and then V (5) >= V (1) and then V (5) <= V (2))
         then
            C := Failure (Out_Of_Range, "r");
         end if;
         if C.Status /= Ok then
            return Failed (C, 5, 2);
         end if;
         declare
            Ri  : constant Dual := Var (V (1), 1);
            Ro  : constant Dual := Var (V (2), 2);
            Cc  : constant Dual := Var (V (3), 3);
            Sy  : constant Dual := Var (V (4), 4);
            R   : constant Dual := Var (V (5), 5);
            One : constant Dual := K (1.0);
            Y   : constant Dual := K (2.0) * K (K_Of (How)) * Sy;  --  flow stress, shear form
            Pp  : constant Dual := (One - Cc * Cc / (Ro * Ro)) / K (2.0) + Ln (Cc / Ri);
            P   : constant Dual := Y * Pp;
            Sr, St : Dual;
         begin
            if R.V <= Cc.V then
               Sr := Y * (Ln (R / Ri) - Pp);
               St := Sr + Y;
            else
               declare
                  H : constant Dual := Y / K (2.0);
               begin
                  Sr := H * (Cc * Cc / (Ro * Ro) - Cc * Cc / (R * R));
                  St := H * (Cc * Cc / (Ro * Ro) + Cc * Cc / (R * R));
               end;
            end if;
            declare
               F  : constant Dual := P * Ri * Ri / (Ro * Ro - Ri * Ri);
               Ur : constant Dual := F * (One - Ro * Ro / (R * R));
               Ut : constant Dual := F * (One + Ro * Ro / (R * R));
               O  : constant array (1 .. 2) of Dual := (Sr - Ur, St - Ut);
               E  : Evaluation;
            begin
               E.N := 5;
               E.M := 2;
               for Out_K in 1 .. 2 loop
                  E.V (Out_K) := O (Out_K).V;
                  for I in 1 .. 5 loop
                     E.G (Out_K, I) := O (Out_K).D (I);
                  end loop;
               end loop;
               return Finite_Or_Error (E, "r");
            end;
         end;
      end;
   end Ev_Residual;

   function Ev_Res_Tresca (V : Real_Array) return Evaluation is (Ev_Residual (V, Tresca));
   function Ev_Res_Mises (V : Real_Array) return Evaluation is
     (Ev_Residual (V, Von_Mises_Closed_Ends));

   Names_Res  : constant Name_Array (1 .. 5) :=
     (Name ("r_i"), Name ("r_o"), Name ("c"), Name ("sy"), Name ("r"));
   Ranges_Res : constant Range_Array (1 .. 5) := (others => Positive_Value);

   function Autofrettage_Residual_Stresses
     (R_I, R_O, C, Sy : Real; How : Criterion; R : Real) return Residual_Result
   is
      E : constant Evaluation :=
        Pick (How, Ev_Res_Tresca'Access, Ev_Res_Mises'Access).all ((R_I, R_O, C, Sy, R));
   begin
      if E.Status.Status /= Ok then
         return (Status => E.Status, others => <>);
      end if;
      declare
         P : constant Real_Result := Autofrettage_Pressure (R_I, R_O, C, Sy, How);
      begin
         if P.Status.Status /= Ok then
            return (Status => P.Status, others => <>);
         end if;
         return (Status => Success, Radial => E.V (1), Hoop => E.V (2),
                 Bore_Reyields => P.Value > 2.0 * K_Of (How) * Sy * (1.0 - R_I * R_I / (R_O * R_O)));
      end;
   end Autofrettage_Residual_Stresses;

   function Autofrettage_Residual_Stresses_Propagate
     (Values, Std_Devs : Real_Array; How : Criterion; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (Names_Res, Ranges_Res, Values, Std_Devs, Correlation,
                 Pick (How, Ev_Res_Tresca'Access, Ev_Res_Mises'Access)));

   function Autofrettage_Residual_Stresses_U
     (R_I, R_O, C, Sy : Measured; How : Criterion; R : Measured) return Propagated_Set is
     (Autofrettage_Residual_Stresses_Propagate
        ((R_I.Value, R_O.Value, C.Value, Sy.Value, R.Value),
         (R_I.Std_Dev, R_O.Std_Dev, C.Std_Dev, Sy.Std_Dev, R.Std_Dev), How));

   ---------------------------------------------------------------------------
   --  Thermal stress

   function Ev_Thermal (V : Real_Array) return Evaluation is
   begin
      if V'Length /= 7 then
         return Bad_Values (7, 3);
      end if;
      declare
         E_M : constant Real := V (1);
         Alp : constant Real := V (2);
         Nu  : constant Real := V (3);
         Ri  : constant Real := V (4);
         Ro  : constant Real := V (5);
         Dt  : constant Real := V (6);
         Rr  : constant Real := V (7);
         C   : Outcome := Success;
      begin
         if not Is_Pos (E_M) then
            C := Failure (Out_Of_Range, "e");
         elsif not Is_Pos (Alp) then
            C := Failure (Out_Of_Range, "alpha");
         elsif not (Is_Finite (Nu) and then Nu >= -1.0 and then Nu <= 0.5) then
            C := Failure (Out_Of_Range, "nu");
         elsif not Is_Pos (Ri) then
            C := Failure (Out_Of_Range, "r_i");
         elsif not Is_Pos (Ro) then
            C := Failure (Out_Of_Range, "r_o");
         elsif Ri >= Ro then
            C := Failure (Out_Of_Range, "r_o");
         elsif not Is_Finite (Dt) then
            C := Failure (Out_Of_Range, "dt");
         elsif not (Is_Finite (Rr) and then Rr >= Ri and then Rr <= Ro) then
            C := Failure (Out_Of_Range, "r");
         end if;
         if C.Status /= Ok then
            return Failed (C, 7, 3);
         end if;
         declare
            One  : constant Dual := K (1.0);
            Two  : constant Dual := K (2.0);
            E_D  : constant Dual := Var (E_M, 1);
            A_D  : constant Dual := Var (Alp, 2);
            Nu_D : constant Dual := Var (Nu, 3);
            Ri_D : constant Dual := Var (Ri, 4);
            Ro_D : constant Dual := Var (Ro, 5);
            Dt_D : constant Dual := Var (Dt, 6);
            R_D  : constant Dual := Var (Rr, 7);
            Big_L : constant Dual := Ln (Ro_D / Ri_D);
            Kk    : constant Dual := E_D * A_D * Dt_D / (Two * (One - Nu_D) * Big_L);
            M     : constant Dual := Ri_D * Ri_D / (Ro_D * Ro_D - Ri_D * Ri_D);
            Lr    : constant Dual := Ln (Ro_D / R_D);
            O     : constant array (1 .. 3) of Dual :=
              (Kk * (K (0.0) - Lr - M * (One - Ro_D * Ro_D / (R_D * R_D)) * Big_L),
               Kk * (One - Lr - M * (One + Ro_D * Ro_D / (R_D * R_D)) * Big_L),
               Kk * (One - Two * Lr - Two * M * Big_L));
            Ev    : Evaluation;
         begin
            Ev.N := 7;
            Ev.M := 3;
            for Out_K in 1 .. 3 loop
               Ev.V (Out_K) := O (Out_K).V;
               for I in 1 .. 7 loop
                  Ev.G (Out_K, I) := O (Out_K).D (I);
               end loop;
            end loop;
            return Finite_Or_Error (Ev, "r");
         end;
      end;
   end Ev_Thermal;

   Names_Th  : constant Name_Array (1 .. 7) :=
     (Name ("e"), Name ("alpha"), Name ("nu"), Name ("r_i"), Name ("r_o"), Name ("dt"),
      Name ("r"));
   Ranges_Th : constant Range_Array (1 .. 7) :=
     (Positive_Value, Positive_Value, Nu_Range, Positive_Value, Positive_Value, Any_Value,
      Positive_Value);

   function Thick_Cylinder_Thermal_Stress
     (E, Alpha, Nu, R_I, R_O, Dt, R : Real) return Thermal_Result
   is
      Ev : constant Evaluation := Ev_Thermal ((E, Alpha, Nu, R_I, R_O, Dt, R));
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, others => <>);
      end if;
      return (Status => Success, Radial => Ev.V (1), Hoop => Ev.V (2), Axial => Ev.V (3));
   end Thick_Cylinder_Thermal_Stress;

   function Thick_Cylinder_Thermal_Stress_Propagate
     (Values, Std_Devs : Real_Array; Correlation : Matrix := No_Correlation)
      return Propagated_Set is
     (Propagate (Names_Th, Ranges_Th, Values, Std_Devs, Correlation, Ev_Thermal'Access));

   function Thick_Cylinder_Thermal_Stress_U
     (E, Alpha, Nu, R_I, R_O, Dt, R : Measured) return Propagated_Set is
     (Thick_Cylinder_Thermal_Stress_Propagate
        ((E.Value, Alpha.Value, Nu.Value, R_I.Value, R_O.Value, Dt.Value, R.Value),
         (E.Std_Dev, Alpha.Std_Dev, Nu.Std_Dev, R_I.Std_Dev, R_O.Std_Dev, Dt.Std_Dev,
          R.Std_Dev)));

end Ricemath_Pressure.Limit;
