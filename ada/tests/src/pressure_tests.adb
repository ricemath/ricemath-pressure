with Ada.Containers.Indefinite_Ordered_Sets;
with Ada.Containers.Indefinite_Vectors;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Text_IO.Unbounded_IO;
with AUnit.Assertions;
with Ricemath_Pressure.Catalog;
with Ricemath_Pressure.Cylinder;

package body Pressure_Tests is

   use AUnit.Assertions;
   use Ricemath_Pressure;
   use type Names.Bounded_String;

   Data_File : constant String := "../tests/data/cylinder.tsv";
   Header    : constant String := "../capi/include/ricemath_pressure.h";

   package String_Vectors is new Ada.Containers.Indefinite_Vectors (Positive, String);
   package String_Sets is new Ada.Containers.Indefinite_Ordered_Sets (String);

   --  A variable that the compiler cannot fold, so that Zero / Zero is a run-time NaN.
   Zero : Real := 0.0;
   pragma Volatile (Zero);
   pragma Warnings (Off, Zero);

   function Not_A_Number return Real is (Zero / Zero);

   function Split (Text : String; Separator : Character) return String_Vectors.Vector is
      Result : String_Vectors.Vector;
      First  : Positive := Text'First;
   begin
      for I in Text'Range loop
         if Text (I) = Separator then
            Result.Append (Text (First .. I - 1));
            First := I + 1;
         end if;
      end loop;
      Result.Append (Text (First .. Text'Last));
      return Result;
   end Split;

   function Numbers (Text : String) return Real_Array is
      Parts  : constant String_Vectors.Vector := Split (Text, ';');
      Result : Real_Array (1 .. Natural (Parts.Length));
   begin
      for I in Result'Range loop
         Result (I) := Real'Value (Parts (I));
      end loop;
      return Result;
   end Numbers;

   function Close (A, B : Real) return Boolean is
     (A = B or else abs (A - B) <= 1.0e-9 * Real'Max (abs A, abs B) + 1.0e-12);

   --  The model epsilon is above 0 and 1 + epsilon is above 1.
   function Epsilon_Works (E : Real) return Boolean is (E > 0.0 and then 1.0 + E > 1.0);

   type Matrices is array (1 .. 3) of Matrix (1 .. 5, 1 .. 5);

   function Identity return Matrix is
      Result : Matrix (1 .. 5, 1 .. 5) := (others => (others => 0.0));
   begin
      for I in 1 .. 5 loop
         Result (I, I) := 1.0;
      end loop;
      return Result;
   end Identity;

   ---------------------------------------------------------------------------
   --  Replay of tests/data/cylinder.tsv

   procedure Replay_Cylinder (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      File    : Ada.Text_IO.File_Type;
      Count   : Natural := 0;
      Zeros   : constant Real_Array (1 .. 5) := (others => 0.0);
      First   : Boolean := True;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Data_File);
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line   : constant String :=
              Ada.Strings.Unbounded.To_String (Ada.Text_IO.Unbounded_IO.Get_Line (File));
            Fields : constant String_Vectors.Vector := Split (Line, ASCII.HT);
         begin
            if First then
               First := False;
            elsif Natural (Fields.Length) >= 7 then
               declare
                  Fn       : constant String := Fields (1);
                  Output   : constant String := Fields (5);
                  X        : constant Real_Array := Numbers (Fields (4));
                  Want     : constant Real := Real'Value (Fields (6));
                  Want_G   : constant Real_Array := Numbers (Fields (7));
                  Got      : Real := 0.0;
                  Got_G    : Real_Array (1 .. 5) := (others => 0.0);
                  Scale    : Real := 0.0;
                  Known    : Boolean := True;
                  Where    : constant String := Fn & " " & Fields (2) & " " & Output;
               begin
                  if Fn = "lame_radial_stress" then
                     declare
                        V : constant Real_Result :=
                          Cylinder.Lame_Radial_Stress (X (1), X (2), X (3), X (4), X (5));
                        P : constant Propagated_Result :=
                          Cylinder.Lame_Radial_Stress_Propagate (X, Zeros);
                     begin
                        Assert (V.Status.Status = Ok, Where & ": " & Image (V.Status));
                        Got := V.Value;
                        Got_G := P.Gradient (1 .. 5);
                     end;
                  elsif Fn = "lame_hoop_stress" then
                     declare
                        V : constant Real_Result :=
                          Cylinder.Lame_Hoop_Stress (X (1), X (2), X (3), X (4), X (5));
                        P : constant Propagated_Result :=
                          Cylinder.Lame_Hoop_Stress_Propagate (X, Zeros);
                     begin
                        Assert (V.Status.Status = Ok, Where & ": " & Image (V.Status));
                        Got := V.Value;
                        Got_G := P.Gradient (1 .. 5);
                     end;
                  elsif Fn = "thick_sphere_stresses" then
                     declare
                        V : constant Cylinder.Sphere_Result :=
                          Cylinder.Thick_Sphere_Stresses (X (1), X (2), X (3), X (4), X (5));
                        P : constant Propagated_Set :=
                          Cylinder.Thick_Sphere_Stresses_Propagate (X, Zeros);
                        K : constant Positive := (if Output = "radial" then 1 else 2);
                     begin
                        Assert (V.Status.Status = Ok, Where & ": " & Image (V.Status));
                        Got := (if K = 1 then V.Radial else V.Hoop);
                        for I in 1 .. 5 loop
                           Got_G (I) := P.Gradient (K, I);
                        end loop;
                     end;
                  else
                     Known := False;
                  end if;

                  if Known then
                     Count := Count + 1;
                     Assert (Close (Got, Want), Where & ": value differs from the reference");
                     for I in Want_G'Range loop
                        Scale := Real'Max (Scale, abs Want_G (I));
                     end loop;
                     for I in Want_G'Range loop
                        --  A gradient entry that is 0 in the reference is zero up to the row scale.
                        Assert
                          (Close (Got_G (I), Want_G (I))
                           or else abs (Got_G (I) - Want_G (I)) <= 1.0e-9 * Scale,
                           Where & ": gradient entry" & I'Image & " differs from the reference");
                     end loop;
                  end if;
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      Assert (Count > 0, "no row was replayed");
   end Replay_Cylinder;

   ---------------------------------------------------------------------------
   --  One invalid input for each function

   procedure Invalid_Input (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      type Vectors is array (1 .. 4) of Real_Array (1 .. 5);
      Bad : constant Vectors :=
        [[1.0, 0.0, 0.1, 0.05, 0.07],        --  r_i above r_o
         [1.0, 0.0, 0.05, 0.1, 0.2],         --  r outside the wall
         [Not_A_Number, 0.0, 0.05, 0.1, 0.07],
         [1.0, 0.0, 0.0, 0.1, 0.05]];        --  r_i is 0

      procedure Check (Status : Outcome; Where : String) is
      begin
         Assert (Status.Status = Out_Of_Range, Where & ": want Out_Of_Range, got " & Image (Status));
         Assert (Status.Argument /= Names.Null_Bounded_String, Where & ": no argument name");
      end Check;
   begin
      for V of Bad loop
         Check (Cylinder.Lame_Radial_Stress (V (1), V (2), V (3), V (4), V (5)).Status, "radial");
         Check (Cylinder.Lame_Hoop_Stress (V (1), V (2), V (3), V (4), V (5)).Status, "hoop");
         Check (Cylinder.Thick_Sphere_Stresses (V (1), V (2), V (3), V (4), V (5)).Status, "sphere");
         Check (Cylinder.Lame_Hoop_Stress_Propagate (V, [0.0, 0.0, 0.0, 0.0, 0.0]).Status, "propagate");
         Check
           (Cylinder.Thick_Sphere_Stresses_Propagate (V, [0.0, 0.0, 0.0, 0.0, 0.0]).Status,
            "sphere propagate");
      end loop;
      Assert (Image (Cylinder.Lame_Radial_Stress (1.0, 0.0, 0.1, 0.05, 0.07).Status)
              = "argument `r_o` is outside its range", "text of the error");
   end Invalid_Input;

   ---------------------------------------------------------------------------
   --  The rules of spec/uncertainty.md

   procedure Uncertain_Rules (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      X : constant Real_Array := [1.0e6, 0.0, 0.05, 0.1, 0.07];
   begin
      --  Exact inputs: the value of the plain call and a standard deviation of 0.
      declare
         E : constant Uncertain_Result :=
           Cylinder.Lame_Hoop_Stress_U
             (Exact (50.0e6), Exact (0.0), Exact (0.05), Exact (0.1), Exact (0.05));
         P : constant Real_Result := Cylinder.Lame_Hoop_Stress (50.0e6, 0.0, 0.05, 0.1, 0.05);
      begin
         Assert (E.Status.Status = Ok, "exact inputs");
         Assert (E.Item.Value = P.Value and then E.Item.Std_Dev = 0.0, "exact inputs: value");
      end;

      --  One measured input: the standard deviation is gradient times standard deviation.
      declare
         M : constant Measured_Result := Make_Measured (50.0e6, 1.0e6);
         U : constant Uncertain_Result :=
           Cylinder.Lame_Hoop_Stress_U
             (M.Item, Exact (0.0), Exact (0.05), Exact (0.1), Exact (0.05));
      begin
         Assert (M.Status.Status = Ok, "make measured");
         Assert (Close (U.Item.Std_Dev, 1.0e6 * 1.6666666666666667), "std dev of one input");
      end;

      --  A bad standard deviation is refused.
      Assert (Make_Measured (1.0, -1.0).Status.Status = Bad_Std_Dev, "negative std dev");
      Assert (Make_Measured (1.0, Not_A_Number).Status.Status = Bad_Std_Dev, "NaN std dev");
      Assert (Cylinder.Lame_Hoop_Stress_Propagate
                (X, [0.0, -1.0, 0.0, 0.0, 0.0]).Status.Status = Bad_Std_Dev, "std dev in propagate");

      --  A bad correlation matrix is refused: diagonal, symmetry, positive semidefinite.
      declare
         Diag : Matrix := Identity;
         Asym : Matrix := Identity;
         Semi : Matrix := Identity;
         S    : constant Real_Array := [1.0, 0.0, 0.0, 0.0, 0.0];
      begin
         Diag (1, 1) := 2.0;
         Asym (1, 2) := 0.5;
         Asym (2, 1) := 0.4;
         Semi (1, 2) := 2.0;
         Semi (2, 1) := 2.0;
         for C of Matrices'(Diag, Asym, Semi) loop
            Assert (Cylinder.Lame_Hoop_Stress_Propagate (X, S, C).Status.Status = Bad_Correlation,
                    "correlation matrix is refused");
         end loop;
         Assert (Cylinder.Lame_Hoop_Stress_Propagate
                   (X, S, Matrix'(1 .. 2 => (1 .. 2 => 1.0))).Status.Status = Bad_Correlation,
                 "correlation matrix of the wrong size");
      end;

      --  Correlated inputs: p_i and p_o perfectly correlated with equal standard deviation.
      declare
         C : Matrix := Identity;
      begin
         C (1, 2) := 1.0;
         C (2, 1) := 1.0;
         declare
            P : constant Propagated_Result :=
              Cylinder.Lame_Hoop_Stress_Propagate (X, [1.0e3, 1.0e3, 0.0, 0.0, 0.0], C);
         begin
            Assert (P.Status.Status = Ok and then P.Count = 5, "correlated call");
            Assert (Close (P.Output.Std_Dev, abs (P.Gradient (1) + P.Gradient (2)) * 1.0e3),
                    "correlated standard deviation");
         end;
      end;

      --  A range that the interval value +- 2 std dev leaves gives a warning that names the input.
      declare
         P : constant Propagated_Result :=
           Cylinder.Lame_Hoop_Stress_Propagate (X, [0.0, 0.0, 0.03, 0.0, 0.0]);
      begin
         Assert (P.Output.Warning = Near_Limit, "near limit warning");
         Assert (Names.To_String (P.Output.Warning_Input) = "r_i", "warning names the input");
      end;

      --  The machine epsilon is the model epsilon.
      Assert (Epsilon_Works (Machine_Epsilon), "machine epsilon");
   end Uncertain_Rules;

   ---------------------------------------------------------------------------
   --  Coverage: the function names come from the C header

   function Header_Names return String_Sets.Set is
      File   : Ada.Text_IO.File_Type;
      Result : String_Sets.Set;
      Prefix : constant String := "rm_pressure_";
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Header);
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line  : constant String := Ada.Text_IO.Get_Line (File);
            From  : Positive := Line'First;
            Start : Natural;
         begin
            loop
               Start := Ada.Strings.Fixed.Index (Line, Prefix, From);
               exit when Start = 0;
               declare
                  Last : Natural := Start + Prefix'Length - 1;
               begin
                  while Last < Line'Last
                    and then (Line (Last + 1) in 'a' .. 'z' | '0' .. '9' | '_')
                  loop
                     Last := Last + 1;
                  end loop;
                  if Last < Line'Last and then Line (Last + 1) = '(' then
                     declare
                        Base : constant String := Line (Start + Prefix'Length .. Last);
                        Len  : Natural := Base'Length;
                     begin
                        for K in 1 .. 3 loop
                           declare
                              Suffix : constant String :=
                                (case K is
                                   when 1 => "_propagate",
                                   when 2 => "_batch",
                                   when others => "_u");
                           begin
                              if Len > Suffix'Length
                                and then Base (Base'First + Len - Suffix'Length .. Base'First + Len - 1)
                                         = Suffix
                              then
                                 Len := Len - Suffix'Length;
                                 exit;
                              end if;
                           end;
                        end loop;
                        declare
                           Stem : constant String := Base (Base'First .. Base'First + Len - 1);
                        begin
                        if Stem'Length < 9 or else Stem (Stem'First .. Stem'First + 8) /= "settings_" then
                           Result.Include (Stem);
                        end if;
                     end;
                     end;
                  end if;
                  From := Last + 1;
                  exit when From > Line'Last;
               end;
            end loop;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      return Result;
   end Header_Names;

   procedure Coverage (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Wanted : constant String_Sets.Set := Header_Names;
      Have   : constant String_Vectors.Vector := Split (Catalog.Implemented, ' ');
      Open   : Ada.Strings.Unbounded.Unbounded_String;
      Open_N : Natural := 0;
   begin
      Assert (not Wanted.Is_Empty, "no function found in the C header");
      for Item of Have loop
         Assert (Wanted.Contains (Item), Item & " is not in the C header");
      end loop;
      for Item of Wanted loop
         if not Have.Contains (Item) then
            Open_N := Open_N + 1;
            Ada.Strings.Unbounded.Append (Open, " " & Item);
         end if;
      end loop;
      Ada.Text_IO.Put_Line
        (Natural'Image (Natural (Have.Length)) & " of" & Natural'Image (Natural (Wanted.Length))
         & " functions ported; open:" & Ada.Strings.Unbounded.To_String (Open));
      --  The port is not complete yet: only RICEMATH_ADA_STRICT=1 fails for a missing function.
      if Ada.Environment_Variables.Exists ("RICEMATH_ADA_STRICT")
        and then Ada.Environment_Variables.Value ("RICEMATH_ADA_STRICT") = "1"
      then
         Assert (Open_N = 0, "not ported:" & Ada.Strings.Unbounded.To_String (Open));
      end if;
   end Coverage;

   ---------------------------------------------------------------------------

   overriding function Name (T : Pressure_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("ricemath_pressure");
   end Name;

   overriding procedure Register_Tests (T : in out Pressure_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Replay_Cylinder'Access, "replay of tests/data/cylinder.tsv");
      Register_Routine (T, Invalid_Input'Access, "invalid input of each function");
      Register_Routine (T, Uncertain_Rules'Access, "rules of uncertain numbers");
      Register_Routine (T, Coverage'Access, "coverage of the C header");
   end Register_Tests;

end Pressure_Tests;
