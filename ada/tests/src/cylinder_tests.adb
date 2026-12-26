with Ada.Command_Line;
with AUnit.Assertions;
with Fixture;
with Ricemath_Pressure;           use Ricemath_Pressure;
with Ricemath_Pressure.Uncertain; use Ricemath_Pressure.Uncertain;
with Ricemath_Pressure.Cylinder;  use Ricemath_Pressure.Cylinder;

package body Cylinder_Tests is

   use AUnit.Assertions;

   Data : constant String := "../tests/data/cylinder.tsv";
   --  Two is known only at run time, so that the compiler does not fold the overflow.
   Two          : constant Real := Real (Ada.Command_Line.Argument_Count) + 2.0;
   Not_A_Number : constant Real := (Real'Last * Two) - (Real'Last * Two);

   function Close (A, B : Real) return Boolean is
     (A = B or else abs (A - B) <= 1.0E-9 * Real'Max (abs A, abs B) + 1.0E-12);

   Replayed : Natural := 0;
   Failures : Natural := 0;

   procedure Check_Row
     (Name, Case_Id, Output : String; Inputs : Vector; Value : Real; Gradient : Vector)
   is
      V     : Real;
      G     : Vector (1 .. 5);
      Zeros : constant Vector (1 .. 5) := [others => 0.0];
      Scale : Real := 0.0;
   begin
      if Name = "lame_radial_stress" then
         V := Lame_Radial_Stress (Inputs (1), Inputs (2), Inputs (3), Inputs (4), Inputs (5)).Value;
         G := Lame_Radial_Stress_Propagate (Inputs, Zeros).Gradient;
      elsif Name = "lame_hoop_stress" then
         V := Lame_Hoop_Stress (Inputs (1), Inputs (2), Inputs (3), Inputs (4), Inputs (5)).Value;
         G := Lame_Hoop_Stress_Propagate (Inputs, Zeros).Gradient;
      elsif Name = "thick_sphere_stresses" then
         declare
            S : constant Sphere_Result :=
              Thick_Sphere_Stresses (Inputs (1), Inputs (2), Inputs (3), Inputs (4), Inputs (5));
            P : constant Sphere_Propagated := Thick_Sphere_Stresses_Propagate (Inputs, Zeros);
         begin
            V := (if Output = "radial" then S.Radial else S.Hoop);
            G := (if Output = "radial" then P.Radial.Gradient else P.Hoop.Gradient);
         end;
      else
         return;
      end if;
      Replayed := Replayed + 1;
      if not Close (V, Value) then
         Failures := Failures + 1;
      end if;
      for X of Gradient loop
         Scale := Real'Max (Scale, abs X);
      end loop;
      for I in G'Range loop
         --  A gradient entry that is 0 in the reference is zero up to rounding of the row scale.
         if not Close (G (I), Gradient (I)) and then abs (G (I) - Gradient (I)) > 1.0E-9 * Scale then
            Failures := Failures + 1;
         end if;
      end loop;
      pragma Unreferenced (Case_Id);
   end Check_Row;

   procedure Test_Replay (T : in out AUnit.Test_Cases.Test_Case'Class) is
      N : Natural;
      pragma Unreferenced (T);
   begin
      Replayed := 0;
      Failures := 0;
      N := Fixture.Read (Data, Check_Row'Access);
      Assert (N > 0, "no row in the reference data");
      Assert (Replayed > 0, "no row was replayed");
      Assert (Failures = 0, "rows that differ from the reference data:" & Failures'Image);
   end Test_Replay;

   procedure Test_Invalid_Input (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Bad : constant array (1 .. 3) of Vector (1 .. 5) :=
        [[1.0, 0.0, 0.1, 0.05, 0.07], [1.0, 0.0, 0.05, 0.1, 0.2], [Not_A_Number, 0.0, 0.05, 0.1, 0.07]];
   begin
      for X of Bad loop
         declare
            A : constant Result := Lame_Radial_Stress (X (1), X (2), X (3), X (4), X (5));
            B : constant Result := Lame_Hoop_Stress (X (1), X (2), X (3), X (4), X (5));
            C : constant Sphere_Result := Thick_Sphere_Stresses (X (1), X (2), X (3), X (4), X (5));
         begin
            Assert (A.Status = Out_Of_Range and then B.Status = Out_Of_Range
                    and then C.Status = Out_Of_Range, "status is not out of range");
            Assert (Texts.Length (A.Argument) > 0 and then Texts.Length (A.Reason) > 0
                    and then Texts.Length (C.Argument) > 0, "no argument name or reason");
         end;
      end loop;
      Assert (Texts.To_String (Lame_Hoop_Stress (1.0, 0.0, 0.05, 0.1, 0.2).Argument) = "r",
              "wrong argument name");
      Assert (Lame_Hoop_Stress_Propagate ([1.0, 0.0, 0.1, 0.05, 0.07], [0.0, 0.0, 0.0, 0.0, 0.0])
                .Status = Out_Of_Range, "propagate must give out of range");
   end Test_Invalid_Input;

   procedure Test_Uncertain (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      M     : constant Measured_Result := Make (50.0E6, 1.0E6);
      Plain : constant Result := Lame_Hoop_Stress (50.0E6, 0.0, 0.05, 0.1, 0.05);
      E     : constant Uncertain_Result :=
        Lame_Hoop_Stress_U (Exact (50.0E6), Exact (0.0), Exact (0.05), Exact (0.1), Exact (0.05));
      U     : constant Uncertain_Result :=
        Lame_Hoop_Stress_U (M.Item, Exact (0.0), Exact (0.05), Exact (0.1), Exact (0.05));
      X     : constant Vector (1 .. 5) := [1.0E6, 0.0, 0.05, 0.1, 0.07];
      S     : constant Vector (1 .. 5) := [1.0, 0.0, 0.0, 0.0, 0.0];
      Eye   : constant Matrix (1 .. 5, 1 .. 5) :=
        [for I in 1 .. 5 => [for J in 1 .. 5 => (if I = J then 1.0 else 0.0)]];
   begin
      Assert (M.Status = Ok, "measured number refused");
      Assert (E.Value = Plain.Value and then E.Std_Dev = 0.0, "exact inputs");
      Assert (Close (U.Std_Dev, 1.0E6 * 1.6666666666666667), "standard deviation");
      Assert (Make (1.0, -1.0).Status = Bad_Std_Dev, "negative standard deviation");
      declare
         A : Matrix (1 .. 5, 1 .. 5) := Eye;
         B : Matrix (1 .. 5, 1 .. 5) := Eye;
         C : Matrix (1 .. 5, 1 .. 5) := Eye;
      begin
         A (1, 2) := 0.5;
         A (2, 1) := 0.4;  --  not symmetric
         B (1, 1) := 2.0;  --  diagonal is not 1
         C (1, 2) := 2.0;
         C (2, 1) := 2.0;  --  not positive semidefinite
         Assert (Lame_Hoop_Stress_Propagate (X, S, A).Status = Bad_Correlation, "asymmetric");
         Assert (Lame_Hoop_Stress_Propagate (X, S, B).Status = Bad_Correlation, "diagonal");
         Assert (Lame_Hoop_Stress_Propagate (X, S, C).Status = Bad_Correlation, "semidefinite");
      end;
      Assert (Lame_Hoop_Stress_Propagate (X, [-1.0, 0.0, 0.0, 0.0, 0.0]).Status = Bad_Std_Dev,
              "negative std dev in propagate");
      --  Perfectly correlated p_i and p_o with equal standard deviation.
      declare
         R : Matrix (1 .. 5, 1 .. 5) := Eye;
         P : Propagated (5);
      begin
         R (1, 2) := 1.0;
         R (2, 1) := 1.0;
         P := Lame_Hoop_Stress_Propagate (X, [1.0E3, 1.0E3, 0.0, 0.0, 0.0], R);
         Assert (P.Status = Ok, "correlated call failed");
         Assert (Close (P.Std_Dev, abs (P.Gradient (1) + P.Gradient (2)) * 1.0E3),
                 "correlated standard deviation");
      end;
   end Test_Uncertain;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Replay'Access, "replay of tests/data/cylinder.tsv");
      Register_Routine (T, Test_Invalid_Input'Access, "invalid input gives a status");
      Register_Routine (T, Test_Uncertain'Access, "uncertain number rules");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("cylinder");
   end Name;

end Cylinder_Tests;
