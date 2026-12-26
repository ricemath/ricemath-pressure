package body Ricemath_Pressure.Cylinder is

   Names : constant String := "p_i,p_o,r_i,r_o,r";

   function Failed (Status : Status_Kind; Argument : String) return Eval is
      E : Eval (2, 5);
   begin
      Fail (E, Status, Argument);
      return E;
   end Failed;

   --  Radial and hoop stress at radius r of a wall a <= r <= b, with M = 2 (cylinder) or 3 (sphere).
   function Lame_Pair (M : Positive; V : Vector) return Eval is
   begin
      if V'Length /= 5 then
         return Failed (Out_Of_Range, "values");
      end if;
      declare
         Pi : constant Real := V (V'First);
         Po : constant Real := V (V'First + 1);
         A  : constant Real := V (V'First + 2);
         B  : constant Real := V (V'First + 3);
         R  : constant Real := V (V'First + 4);
      begin
         if not Is_Finite (Pi) then
            return Failed (Out_Of_Range, "p_i");
         elsif not Is_Finite (Po) then
            return Failed (Out_Of_Range, "p_o");
         elsif not Is_Finite (A) or else A <= 0.0 then
            return Failed (Out_Of_Range, "r_i");
         elsif not Is_Finite (B) or else B <= 0.0 then
            return Failed (Out_Of_Range, "r_o");
         elsif not (A < B) then
            return Failed (Out_Of_Range, "r_o");
         elsif not Is_Finite (R) then
            return Failed (Out_Of_Range, "r");
         elsif not (A <= R and then R <= B) then
            return Failed (Out_Of_Range, "r");
         end if;
         declare
            Mf  : constant Real := Real (M);
            Am  : constant Real := A ** M;
            Bm  : constant Real := B ** M;
            --  b^m - a^m as a product, so that a thin wall keeps its digits.
            D   : constant Real :=
              (if M = 2 then (B - A) * (B + A) else (B - A) * (B * B + A * B + A * A));
            Hoop_Weight : constant Real := (if M = 2 then 1.0 else 0.5);
            K   : constant Real := ((A / R) ** M) * Bm;
            N0  : constant Real := Pi * Am - Po * Bm;
            Dp  : constant Real := Pi - Po;
            Am1 : constant Real := A ** (M - 1);
            Bm1 : constant Real := B ** (M - 1);
            Dn0 : constant Vector (1 .. 5) := [Am, -Bm, Mf * Pi * Am1, -Mf * Po * Bm1, 0.0];
            Ddp : constant Vector (1 .. 5) := [1.0, -1.0, 0.0, 0.0, 0.0];
            Dk  : constant Vector (1 .. 5) := [0.0, 0.0, Mf * K / A, Mf * K / B, -Mf * K / R];
            Dd  : constant Vector (1 .. 5) := [0.0, 0.0, -Mf * Am1, Mf * Bm1, 0.0];
            W   : constant Vector (1 .. 2) := [-1.0, Hoop_Weight];
            E   : Eval (2, 5);
         begin
            for O in 1 .. 2 loop
               declare
                  S : constant Real := (N0 + W (O) * Dp * K) / D;
               begin
                  E.Value (O) := S;
                  for I in 1 .. 5 loop
                     E.Gradient (O, I) :=
                       (Dn0 (I) + W (O) * (Ddp (I) * K + Dp * Dk (I))) / D - S * Dd (I) / D;
                  end loop;
               end;
            end loop;
            Check_Finite (E, "r");
            return E;
         end;
      end;
   end Lame_Pair;

   function Cyl (V : Vector) return Eval is (Lame_Pair (2, V));
   function Sph (V : Vector) return Eval is (Lame_Pair (3, V));

   --  Evaluators for one output: Cylinder radial and hoop, Sphere radial and hoop.
   function Plain (M : Positive; Index : Positive; V : Vector) return Result is
      E : constant Eval := Lame_Pair (M, V);
      R : Result;
   begin
      if E.Status /= Ok then
         R.Status := E.Status;
         R.Argument := E.Argument;
         R.Reason := E.Reason;
      else
         R.Value := E.Value (Index);
      end if;
      return R;
   end Plain;

   function Lame_Radial_Stress (P_I, P_O, R_I, R_O, R : Real) return Result is
     (Plain (2, 1, [P_I, P_O, R_I, R_O, R]));

   function Lame_Hoop_Stress (P_I, P_O, R_I, R_O, R : Real) return Result is
     (Plain (2, 2, [P_I, P_O, R_I, R_O, R]));

   function Lame_Radial_Stress_U (P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result is
     (Measured_Call (Names, Cyl'Access, 1, [P_I, P_O, R_I, R_O, R]));

   function Lame_Hoop_Stress_U (P_I, P_O, R_I, R_O, R : Measured) return Uncertain_Result is
     (Measured_Call (Names, Cyl'Access, 2, [P_I, P_O, R_I, R_O, R]));

   function Lame_Radial_Stress_Propagate
     (Values : Vector; Std_Devs : Vector; Correlation : Matrix := No_Matrix) return Propagated is
     (Propagate (Names, Cyl'Access, 1, Values, Std_Devs, Correlation));

   function Lame_Hoop_Stress_Propagate
     (Values : Vector; Std_Devs : Vector; Correlation : Matrix := No_Matrix) return Propagated is
     (Propagate (Names, Cyl'Access, 2, Values, Std_Devs, Correlation));

   function Thick_Sphere_Stresses (P_I, P_O, R_I, R_O, R : Real) return Sphere_Result is
      E : constant Eval := Lame_Pair (3, [P_I, P_O, R_I, R_O, R]);
      S : Sphere_Result;
   begin
      if E.Status /= Ok then
         S.Status := E.Status;
         S.Argument := E.Argument;
         S.Reason := E.Reason;
      else
         S.Radial := E.Value (1);
         S.Hoop := E.Value (2);
      end if;
      return S;
   end Thick_Sphere_Stresses;

   function Thick_Sphere_Stresses_U (P_I, P_O, R_I, R_O, R : Measured) return Sphere_Uncertain is
      Inputs : constant Measured_Array := [P_I, P_O, R_I, R_O, R];
      S      : Sphere_Uncertain;
   begin
      S.Radial := Measured_Call (Names, Sph'Access, 1, Inputs);
      S.Hoop := Measured_Call (Names, Sph'Access, 2, Inputs);
      if S.Radial.Status /= Ok then
         S.Status := S.Radial.Status;
         S.Argument := S.Radial.Argument;
         S.Reason := S.Radial.Reason;
      end if;
      return S;
   end Thick_Sphere_Stresses_U;

   function Thick_Sphere_Stresses_Propagate
     (Values : Vector; Std_Devs : Vector; Correlation : Matrix := No_Matrix)
      return Sphere_Propagated
   is
      S : Sphere_Propagated (Values'Length);
   begin
      S.Radial := Propagate (Names, Sph'Access, 1, Values, Std_Devs, Correlation);
      S.Hoop := Propagate (Names, Sph'Access, 2, Values, Std_Devs, Correlation);
      if S.Radial.Status /= Ok then
         S.Status := S.Radial.Status;
         S.Argument := S.Radial.Argument;
         S.Reason := S.Radial.Reason;
      end if;
      return S;
   end Thick_Sphere_Stresses_Propagate;

end Ricemath_Pressure.Cylinder;
