with Ada.Containers.Indefinite_Ordered_Sets;
with Ada.Characters.Handling;
with Ada.Directories;
with Ada.Containers.Indefinite_Vectors;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Text_IO.Unbounded_IO;
with AUnit.Assertions;
with Interfaces;
with Ricemath_Pressure.Batch;
with Ricemath_Pressure.Settings_Data;
with Ricemath_Pressure.Cylinder;
with Ricemath_Pressure.Engine;
with Ricemath_Pressure.External;
with Ricemath_Pressure.Limit;
with Ricemath_Pressure.Piping;
with Ricemath_Pressure.Settings;
with Ricemath_Pressure.Thickness;

package body Pressure_Tests is

   use AUnit.Assertions;
   use Ricemath_Pressure;
   use type Names.Bounded_String;
   use type Limit.Length_Kind;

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
   --  Replay of the other functions of tests/data/cylinder.tsv and tests/data/external.tsv

   function Ends_Of (Text : String) return Cylinder.End_Condition is
     (if Text = "open" then Cylinder.Open
      elsif Text = "closed" then Cylinder.Closed
      else Cylinder.Plane_Strain);

   function Criterion_Of (Text : String) return Limit.Criterion is
     (if Text = "mises" then Limit.Von_Mises_Closed_Ends else Limit.Tresca);

   procedure Replay_File (File_Name : String; Count : in out Natural) is
      File  : Ada.Text_IO.File_Type;
      First : Boolean := True;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, File_Name);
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
                  Fn     : constant String := Fields (1);
                  Opt    : constant String := Fields (3);
                  Output : constant String := Fields (5);
                  X      : constant Real_Array := Numbers (Fields (4));
                  Want   : constant Real := Real'Value (Fields (6));
                  Want_G : constant Real_Array := Numbers (Fields (7));
                  Zeros  : constant Real_Array (X'Range) := (others => 0.0);
                  Where  : constant String := Fn & " " & Fields (2) & " " & Output;
                  Got    : Real := 0.0;
                  Got_G  : Real_Array (1 .. 11) := (others => 0.0);
                  Known  : Boolean := True;
                  Scale  : Real := 0.0;
                  --  The index of the output of a function with several outputs.
                  K      : constant Positive :=
                    (if Fn = "thin_wall_membrane_stresses" then
                       (if Output = "hoop" then 1 elsif Output = "axial" then 2 else 3)
                     elsif Output = "radial" or else Output = "midspan" or else Output = "ratio" then 1
                     elsif Output = "saddle" or else Output = "margin" then 2
                     elsif Output = "hoop" then 2
                     elsif Output = "axial" then 3
                     elsif Output = "von_mises" then 4
                     elsif Output = "tresca" then 5
                     elsif Output = "safety_factor" then 6
                     else 1);
                  procedure Take_Set (S : Propagated_Set; V : Real; Status : Outcome) is
                  begin
                     Assert (Status.Status = Ok, Where & ": " & Image (Status));
                     Got := V;
                     for I in X'Range loop
                        Got_G (I) := S.Gradient (K, I);
                     end loop;
                  end Take_Set;
                  procedure Take_One (P : Propagated_Result; V : Real_Result) is
                  begin
                     Assert (V.Status.Status = Ok, Where & ": " & Image (V.Status));
                     Got := V.Value;
                     for I in X'Range loop
                        Got_G (I) := P.Gradient (I);
                     end loop;
                  end Take_One;
               begin
                  if Fn = "thick_cylinder_axial_stress" then
                     Take_One
                       (Cylinder.Thick_Cylinder_Axial_Stress_Propagate (X, Zeros, Ends_Of (Opt)),
                        Cylinder.Thick_Cylinder_Axial_Stress
                          (X (1), X (2), X (3), X (4), X (5), Ends_Of (Opt)));
                  elsif Fn = "lame_radial_displacement" then
                     Take_One
                       (Cylinder.Lame_Radial_Displacement_Propagate (X, Zeros, Ends_Of (Opt)),
                        Cylinder.Lame_Radial_Displacement
                          (X (1), X (2), X (3), X (4), X (5), X (6), X (7), Ends_Of (Opt)));
                  elsif Fn = "thin_wall_required_thickness" then
                     declare
                        W : constant Cylinder.Shape :=
                          (if Opt = "sphere" then Cylinder.Sphere else Cylinder.Tube);
                     begin
                        Take_One
                          (Cylinder.Thin_Wall_Required_Thickness_Propagate (X, Zeros, W),
                           Cylinder.Thin_Wall_Required_Thickness (X (1), X (2), X (3), X (4), W));
                     end;
                  elsif Fn = "compound_cylinder_interface_pressure" then
                     Take_One
                       (Cylinder.Compound_Cylinder_Interface_Pressure_Propagate (X, Zeros),
                        Cylinder.Compound_Cylinder_Interface_Pressure
                          (X (1), X (2), X (3), X (4), X (5), X (6), X (7), X (8)));
                  elsif Fn = "thin_wall_membrane_stresses" then
                     declare
                        Colon : constant Natural := Ada.Strings.Fixed.Index (Opt, ":");
                        W : constant Cylinder.Shape :=
                          (if Opt (Opt'First .. Colon - 1) = "sphere" then Cylinder.Sphere
                           else Cylinder.Tube);
                        En : constant Cylinder.End_Condition := Ends_Of (Opt (Colon + 1 .. Opt'Last));
                        R : constant Cylinder.Membrane_Result :=
                          Cylinder.Thin_Wall_Membrane_Stresses (X (1), X (2), X (3), W, En);
                     begin
                        Take_Set
                          (Cylinder.Thin_Wall_Membrane_Stresses_Propagate (X, Zeros, W, En),
                           (if K = 1 then R.Hoop elsif K = 2 then R.Axial else R.Radial),
                           R.Status);
                     end;
                  elsif Fn = "thick_cylinder_bore_check" then
                     declare
                        En : constant Cylinder.End_Condition := Ends_Of (Opt);
                        R : constant Cylinder.Bore_Result :=
                          Cylinder.Thick_Cylinder_Bore_Check
                            (X (1), X (2), X (3), X (4), X (5), X (6), En);
                     begin
                        Take_Set
                          (Cylinder.Thick_Cylinder_Bore_Check_Propagate (X, Zeros, En),
                           (case K is
                              when 1 => R.Radial, when 2 => R.Hoop, when 3 => R.Axial,
                              when 4 => R.Von_Mises, when 5 => R.Tresca,
                              when others => R.Safety_Factor),
                           R.Status);
                     end;
                  elsif Fn = "compound_cylinder_stresses" then
                     declare
                        R : constant Cylinder.Compound_Result :=
                          Cylinder.Compound_Cylinder_Stresses
                            (X (1), X (2), X (3), X (4), X (5), X (6), X (7), X (8), X (9),
                             X (10), X (11));
                     begin
                        Take_Set
                          (Cylinder.Compound_Cylinder_Stresses_Propagate (X, Zeros),
                           (if K = 1 then R.Radial else R.Hoop), R.Status);
                     end;
                  elsif Fn = "external_collapse_long" then
                     Take_One
                       (External.External_Collapse_Long_Propagate (X, Zeros),
                        External.External_Collapse_Long (X (1), X (2), X (3), X (4)));
                  elsif Fn = "external_collapse_finite" then
                     Take_One
                       (External.External_Collapse_Finite_Propagate (X, Zeros),
                        External.External_Collapse_Finite (X (1), X (2), X (3), X (4), X (5)));
                  elsif Fn = "external_strain_factor" then
                     Take_One
                       (External.External_Strain_Factor_Propagate (X, Zeros),
                        External.External_Strain_Factor (X (1), X (2), X (3), X (4)));
                  elsif Fn = "pipe_pressure_thickness" then
                     Take_One
                       (Piping.Pipe_Pressure_Thickness_Propagate (X, Zeros),
                        Piping.Pipe_Pressure_Thickness (X (1), X (2), X (3)));
                  elsif Fn = "pipe_pressure_thickness_simple" then
                     Take_One
                       (Piping.Pipe_Pressure_Thickness_Simple_Propagate (X, Zeros),
                        Piping.Pipe_Pressure_Thickness_Simple (X (1), X (2), X (3)));
                  elsif Fn = "pipe_pressure_from_thickness" then
                     Take_One
                       (Piping.Pipe_Pressure_From_Thickness_Propagate (X, Zeros),
                        Piping.Pipe_Pressure_From_Thickness (X (1), X (2), X (3)));
                  elsif Fn = "pipe_thickness_with_allowances" then
                     Take_One
                       (Piping.Pipe_Thickness_With_Allowances_Propagate (X, Zeros),
                        Piping.Pipe_Thickness_With_Allowances (X (1), X (2)));
                  elsif Fn = "pipe_order_thickness" then
                     Take_One
                       (Piping.Pipe_Order_Thickness_Propagate (X, Zeros),
                        Piping.Pipe_Order_Thickness (X (1), X (2)));
                  elsif Fn = "pipe_bending_stress" then
                     Take_One
                       (Piping.Pipe_Bending_Stress_Propagate (X, Zeros),
                        Piping.Pipe_Bending_Stress (X (1), X (2), X (3), X (4), X (5)));
                  elsif Fn = "pipe_torsion_stress" then
                     Take_One
                       (Piping.Pipe_Torsion_Stress_Propagate (X, Zeros),
                        Piping.Pipe_Torsion_Stress (X (1), X (2)));
                  elsif Fn = "pipe_displacement_stress" then
                     Take_One
                       (Piping.Pipe_Displacement_Stress_Propagate (X, Zeros),
                        Piping.Pipe_Displacement_Stress (X (1), X (2), X (3)));
                  elsif Fn = "pipe_sustained_stress" then
                     Take_One
                       (Piping.Pipe_Sustained_Stress_Propagate (X, Zeros),
                        Piping.Pipe_Sustained_Stress (X (1), X (2), X (3), X (4), X (5), X (6), X (7), X (8), X (9), X (10), X (11)));
                  elsif Fn = "saddle_longitudinal_stress" then
                     Take_One
                       (Piping.Saddle_Longitudinal_Stress_Propagate (X, Zeros),
                        Piping.Saddle_Longitudinal_Stress (X (1), X (2), X (3), X (4)));
                  elsif Fn = "saddle_shear_stress" then
                     Take_One
                       (Piping.Saddle_Shear_Stress_Propagate (X, Zeros),
                        Piping.Saddle_Shear_Stress (X (1), X (2), X (3)));
                  elsif Fn = "pipe_sustained_check" then
                     declare
                        R : constant Piping.Check_Result := Piping.Pipe_Sustained_Check (X (1), X (2));
                     begin
                        Take_Set (Piping.Pipe_Sustained_Check_Propagate (X, Zeros),
                                  (if K = 1 then R.Ratio else R.Margin), R.Status);
                     end;
                  elsif Fn = "saddle_bending_moments" then
                     declare
                        R : constant Piping.Moments_Result :=
                          Piping.Saddle_Bending_Moments (X (1), X (2), X (3), X (4), X (5));
                     begin
                        Take_Set (Piping.Saddle_Bending_Moments_Propagate (X, Zeros),
                                  (if K = 1 then R.Midspan else R.Saddle), R.Status);
                     end;
                  elsif Fn = "autofrettage_pressure" then
                     Take_One
                       (Limit.Autofrettage_Pressure_Propagate (X, Zeros, Criterion_Of (Opt)),
                        Limit.Autofrettage_Pressure (X (1), X (2), X (3), X (4), Criterion_Of (Opt)));
                  elsif Fn = "full_yield_pressure" then
                     Take_One
                       (Limit.Full_Yield_Pressure_Propagate (X, Zeros, Criterion_Of (Opt)),
                        Limit.Full_Yield_Pressure (X (1), X (2), X (3), Criterion_Of (Opt)));
                  elsif Fn = "autofrettage_residual_stresses" then
                     declare
                        R : constant Limit.Residual_Result :=
                          Limit.Autofrettage_Residual_Stresses
                            (X (1), X (2), X (3), X (4), Criterion_Of (Opt), X (5));
                     begin
                        Take_Set (Limit.Autofrettage_Residual_Stresses_Propagate
                                    (X, Zeros, Criterion_Of (Opt)),
                                  (if K = 1 then R.Radial else R.Hoop), R.Status);
                     end;
                  elsif Fn = "thick_cylinder_thermal_stress" then
                     declare
                        R : constant Limit.Thermal_Result :=
                          Limit.Thick_Cylinder_Thermal_Stress
                            (X (1), X (2), X (3), X (4), X (5), X (6), X (7));
                     begin
                        Take_Set (Limit.Thick_Cylinder_Thermal_Stress_Propagate (X, Zeros),
                                  (case K is when 1 => R.Radial, when 2 => R.Hoop, when others => R.Axial),
                                  R.Status);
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
   end Replay_File;

   procedure Replay_Rest (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Count : Natural := 0;
   begin
      Replay_File (Data_File, Count);
      Replay_File ("../tests/data/external.tsv", Count);
      Replay_File ("../tests/data/piping.tsv", Count);
      Assert (Count >= 100, "too few rows replayed:" & Count'Image);
   end Replay_Rest;

   ---------------------------------------------------------------------------
   --  Replay of tests/data/thickness.tsv, and one invalid input for each function

   package TH renames Ricemath_Pressure.Thickness;

   function Output_Index (Output : String) return Positive is
     (if Output = "crown" or else Output = "hoop" or else Output = "removed"
        or else Output = "operating" then 1
      elsif Output = "equator_meridian" or else Output = "meridian" or else Output = "shell"
        or else Output = "seating" then 2
      elsif Output = "equator_hoop" or else Output = "nozzle" or else Output = "governing" then 3
      elsif Output = "extra" or else Output = "bolt_area" then 4
      elsif Output = "spare" then 5
      elsif Output = "difference" then 6
      else 1);

   procedure Replay_Thickness (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      File  : Ada.Text_IO.File_Type;
      First : Boolean := True;
      Count : Natural := 0;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, "../tests/data/thickness.tsv");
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
                  Fn     : constant String := Fields (1);
                  Opt    : constant String := Fields (3);
                  Output : constant String := Fields (5);
                  X      : constant Real_Array := Numbers (Fields (4));
                  Want   : constant Real := Real'Value (Fields (6));
                  Want_G : constant Real_Array := Numbers (Fields (7));
                  Zeros  : constant Real_Array (X'Range) := (others => 0.0);
                  Where  : constant String := Fn & " " & Fields (2) & " " & Output;
                  K      : constant Positive := Output_Index (Output);
                  Edge   : constant TH.Cover_Edge :=
                    (if Opt = "clamped" then TH.Clamped else TH.Free_Turning);
                  Got    : Real := 0.0;
                  Got_G  : Real_Array (1 .. 8) := (others => 0.0);
                  Known  : Boolean := True;
                  Scale  : Real := 0.0;
                  procedure Take_Set (S : Propagated_Set; V : Real; Status : Outcome) is
                  begin
                     Assert (Status.Status = Ok, Where & ": " & Image (Status));
                     Assert (S.Status.Status = Ok, Where & ": " & Image (S.Status));
                     Got := V;
                     for I in X'Range loop
                        Got_G (I) := S.Gradient (K, I);
                     end loop;
                  end Take_Set;
                  procedure Take_One (P : Propagated_Result; V : Real_Result) is
                  begin
                     Assert (V.Status.Status = Ok, Where & ": " & Image (V.Status));
                     Assert (P.Status.Status = Ok, Where & ": " & Image (P.Status));
                     Got := V.Value;
                     for I in X'Range loop
                        Got_G (I) := P.Gradient (I);
                     end loop;
                  end Take_One;
               begin
                  if Fn = "cylinder_thickness_hoop" then
                     Take_One (TH.Cylinder_Thickness_Hoop_Propagate (X, Zeros),
                               TH.Cylinder_Thickness_Hoop (X (1), X (2), X (3), X (4)));
                  elsif Fn = "cylinder_pressure_hoop" then
                     Take_One (TH.Cylinder_Pressure_Hoop_Propagate (X, Zeros),
                               TH.Cylinder_Pressure_Hoop (X (1), X (2), X (3), X (4)));
                  elsif Fn = "cylinder_thickness_axial" then
                     Take_One (TH.Cylinder_Thickness_Axial_Propagate (X, Zeros),
                               TH.Cylinder_Thickness_Axial (X (1), X (2), X (3), X (4)));
                  elsif Fn = "cylinder_pressure_axial" then
                     Take_One (TH.Cylinder_Pressure_Axial_Propagate (X, Zeros),
                               TH.Cylinder_Pressure_Axial (X (1), X (2), X (3), X (4)));
                  elsif Fn = "sphere_thickness" then
                     Take_One (TH.Sphere_Thickness_Propagate (X, Zeros),
                               TH.Sphere_Thickness (X (1), X (2), X (3), X (4)));
                  elsif Fn = "sphere_pressure" then
                     Take_One (TH.Sphere_Pressure_Propagate (X, Zeros),
                               TH.Sphere_Pressure (X (1), X (2), X (3), X (4)));
                  elsif Fn = "ellipsoidal_head_thickness" then
                     Take_One (TH.Ellipsoidal_Head_Thickness_Propagate (X, Zeros),
                               TH.Ellipsoidal_Head_Thickness (X (1), X (2), X (3), X (4), X (5)));
                  elsif Fn = "ellipsoidal_head_pressure" then
                     Take_One (TH.Ellipsoidal_Head_Pressure_Propagate (X, Zeros),
                               TH.Ellipsoidal_Head_Pressure (X (1), X (2), X (3), X (4), X (5)));
                  elsif Fn = "conical_shell_thickness" then
                     Take_One (TH.Conical_Shell_Thickness_Propagate (X, Zeros),
                               TH.Conical_Shell_Thickness (X (1), X (2), X (3), X (4), X (5)));
                  elsif Fn = "conical_shell_pressure" then
                     Take_One (TH.Conical_Shell_Pressure_Propagate (X, Zeros),
                               TH.Conical_Shell_Pressure (X (1), X (2), X (3), X (4), X (5)));
                  elsif Fn = "flat_circular_cover_thickness" then
                     Take_One (TH.Flat_Circular_Cover_Thickness_Propagate (X, Zeros, Edge),
                               TH.Flat_Circular_Cover_Thickness (X (1), X (2), X (3), X (4), X (5), Edge));
                  elsif Fn = "flat_circular_cover_pressure" then
                     Take_One (TH.Flat_Circular_Cover_Pressure_Propagate (X, Zeros, Edge),
                               TH.Flat_Circular_Cover_Pressure (X (1), X (2), X (3), X (4), X (5), Edge));
                  elsif Fn = "ellipsoidal_head_stresses" then
                     declare
                        R : constant TH.Head_Stresses_Result :=
                          TH.Ellipsoidal_Head_Stresses (X (1), X (2), X (3), X (4));
                     begin
                        Take_Set (TH.Ellipsoidal_Head_Stresses_Propagate (X, Zeros),
                                  (case K is when 1 => R.Crown, when 2 => R.Equator_Meridian,
                                     when others => R.Equator_Hoop), R.Status);
                     end;
                  elsif Fn = "conical_shell_stresses" then
                     declare
                        R : constant TH.Cone_Stresses_Result :=
                          TH.Conical_Shell_Stresses (X (1), X (2), X (3), X (4));
                     begin
                        Take_Set (TH.Conical_Shell_Stresses_Propagate (X, Zeros),
                                  (if K = 1 then R.Hoop else R.Meridian), R.Status);
                     end;
                  elsif Fn = "opening_area_balance" then
                     declare
                        R : constant TH.Opening_Result :=
                          TH.Opening_Area_Balance
                            (X (1), X (2), X (3), X (4), X (5), X (6), X (7), X (8));
                     begin
                        Take_Set (TH.Opening_Area_Balance_Propagate (X, Zeros),
                                  (case K is when 1 => R.Removed, when 2 => R.Shell,
                                     when 3 => R.Nozzle, when 4 => R.Extra, when 5 => R.Spare,
                                     when others => R.Difference), R.Status);
                     end;
                  elsif Fn = "flange_bolt_loads" then
                     declare
                        R : constant TH.Bolt_Result :=
                          TH.Flange_Bolt_Loads (X (1), X (2), X (3), X (4), X (5), X (6));
                     begin
                        Take_Set (TH.Flange_Bolt_Loads_Propagate (X, Zeros),
                                  (case K is when 1 => R.Operating, when 2 => R.Seating,
                                     when 3 => R.Governing, when others => R.Bolt_Area), R.Status);
                     end;
                  else
                     Known := False;
                  end if;
                  Assert (Known, Where & ": function not known to the replay");
                  Count := Count + 1;
                  Assert (Close (Got, Want), Where & ": value differs from the reference");
                  for I in Want_G'Range loop
                     Scale := Real'Max (Scale, abs Want_G (I));
                  end loop;
                  for I in Want_G'Range loop
                     Assert
                       (Close (Got_G (I), Want_G (I))
                        or else abs (Got_G (I) - Want_G (I)) <= 1.0e-9 * Scale,
                        Where & ": gradient entry" & I'Image & " differs from the reference");
                  end loop;
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      Assert (Count >= 70, "too few rows replayed:" & Count'Image);
   end Replay_Thickness;

   --  Gradients of a product of 1e200 with 1e200 overflow; the engine must keep the result.
   function Slopes_Big_Small (Values : Real_Array) return Engine.Evaluation is
      Result : Engine.Evaluation;
   begin
      Result.Status := (Status => Ok, Argument => Names.Null_Bounded_String, others => <>);
      Result.N := 2;
      Result.M := 1;
      Result.V (1) := Values (1) + Values (2);
      Result.G (1, 1) := 1.0e200;
      Result.G (1, 2) := 1.0;
      return Result;
   end Slopes_Big_Small;

   function Slopes_Big_Big (Values : Real_Array) return Engine.Evaluation is
      Result : Engine.Evaluation;
   begin
      Result.Status := (Status => Ok, Argument => Names.Null_Bounded_String, others => <>);
      Result.N := 2;
      Result.M := 1;
      Result.V (1) := Values (1) + Values (2);
      Result.G (1, 1) := 1.0e200;
      Result.G (1, 2) := 1.0e200;
      return Result;
   end Slopes_Big_Big;

   procedure Overflow_Keeps_Sd (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Input_Names : constant Engine.Name_Array :=
        (Engine.Name ("a"), Engine.Name ("b"));
      Ranges : constant Engine.Range_Array :=
        (1 => (Low => -Real'Last, High => Real'Last),
         2 => (Low => -Real'Last, High => Real'Last));
      Corr : Matrix (1 .. 2, 1 .. 2) := (others => (others => 0.0));
      S1, S2 : Propagated_Set;
   begin
      --  Slopes [1e200, 1], deviations [0, 1], no correlation: the true value is 1.
      S1 := Engine.Propagate
        (Input_Names, Ranges, (0.0, 1.0), (0.0, 1.0), No_Correlation,
         Slopes_Big_Small'Access);
      Assert (S1.Status.Status = Ok, "case 1: " & Image (S1.Status));
      Assert (S1.Outputs (1).Available, "case 1: not available");
      Assert (Close (S1.Outputs (1).Item.Std_Dev, 1.0),
              "case 1: standard deviation is not 1");

      --  Slopes [1e200, 1e200], deviations [1, 1], correlation -0.5: the true value is 1e200.
      Corr := ((1.0, -0.5), (-0.5, 1.0));
      S2 := Engine.Propagate
        (Input_Names, Ranges, (0.0, 0.0), (1.0, 1.0), Corr, Slopes_Big_Big'Access);
      Assert (S2.Status.Status = Ok, "case 2: " & Image (S2.Status));
      Assert (S2.Outputs (1).Available, "case 2: not available");
      Assert (Close (S2.Outputs (1).Item.Std_Dev, 1.0e200),
              "case 2: standard deviation is not 1e200");
   end Overflow_Keeps_Sd;

   procedure Thickness_Invalid (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      procedure Named (Status : Outcome; Argument : String; Where : String) is
      begin
         Assert (Status.Status = Out_Of_Range, Where & ": want Out_Of_Range, got " & Image (Status));
         Assert (Names.To_String (Status.Argument) = Argument,
                 Where & ": argument is " & Names.To_String (Status.Argument));
      end Named;
      use TH;
   begin
      Named (Cylinder_Thickness_Hoop (1.0, 0.5, 100.0, 1.5).Status, "e", "hoop thickness");
      Named (Cylinder_Thickness_Hoop (200.0, 0.5, 100.0, 1.0).Status, "p", "hoop impossible");
      Named (Cylinder_Pressure_Hoop (0.1, 0.0, 100.0, 1.0).Status, "r", "hoop pressure");
      Named (Cylinder_Thickness_Axial (-1.0, 0.5, 100.0, 1.0).Status, "p", "axial thickness");
      Named (Cylinder_Pressure_Axial (0.1, 0.5, 0.0, 1.0).Status, "s", "axial pressure");
      Named (Sphere_Thickness (300.0, 0.5, 100.0, 1.0).Status, "p", "sphere thickness");
      Named (Sphere_Pressure (0.1, 0.5, 100.0, 0.0).Status, "e", "sphere pressure");
      Named (Ellipsoidal_Head_Stresses (1.0, 0.5, 0.0, 0.01).Status, "b", "head stresses");
      Named (Ellipsoidal_Head_Thickness (1.0, 0.5, 0.25, 0.0, 1.0).Status, "s", "head thickness");
      Named (Ellipsoidal_Head_Pressure (-0.1, 0.5, 0.25, 100.0, 1.0).Status, "t", "head pressure");
      Named (Conical_Shell_Stresses (1.0, 0.5, 0.01, 1.6).Status, "alpha", "cone stresses");
      Named (Conical_Shell_Thickness (1.0, 0.5, 100.0, 1.0, -0.1).Status, "alpha", "cone thickness");
      Named (Conical_Shell_Pressure (0.01, 0.0, 100.0, 1.0, 0.3).Status, "r", "cone pressure");
      Named (Flat_Circular_Cover_Thickness (0.0, 0.3, 100.0, 1.0, 0.3, Clamped).Status, "p", "cover thickness");
      Named (Flat_Circular_Cover_Pressure (0.01, 0.3, 100.0, 1.0, 0.9, Free_Turning).Status, "nu", "cover pressure");
      Named (Opening_Area_Balance (0.1, 0.0, 0.01, 0.05, 0.0, 0.0, 0.0, 0.0).Status, "width", "opening");
      Named (Flange_Bolt_Loads (0.5, 0.0, 1.0, 1.0, 1.0, 1.0).Status, "b", "bolts");
      Named (Cylinder_Thickness_Hoop_Propagate ([1.0, 0.5, 100.0, 1.5], [0.0, 0.0, 0.0, 0.0]).Status, "e", "propagate");
      Named (Cylinder_Thickness_Hoop_U (Exact (1.0), Exact (0.5), Exact (100.0), Exact (1.5)).Status, "e", "u form");
   end Thickness_Invalid;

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
      --  One invalid input for each other function: the status and the argument name.
      declare
         procedure Named (Status : Outcome; Argument : String; Where : String) is
         begin
            Assert (Status.Status = Out_Of_Range, Where & ": want Out_Of_Range, got " & Image (Status));
            Assert (Names.To_String (Status.Argument) = Argument,
                    Where & ": argument is " & Names.To_String (Status.Argument));
         end Named;
         use Cylinder;
      begin
         Named (Thick_Cylinder_Axial_Stress (1.0, 0.0, 0.1, 0.05, 0.3, Closed).Status, "r_o", "axial");
         Named (Lame_Radial_Displacement (1.0, 0.0, 0.05, 0.1, 0.07, 0.0, 0.3, Open).Status, "E", "displacement");
         Named (Thin_Wall_Required_Thickness (1.0, 0.5, 100.0, 1.5, Cylinder.Tube).Status,
                "joint_efficiency", "thickness");
         Named (Compound_Cylinder_Interface_Pressure (1.0e-5, 0.0, 0.05, 0.1, 2.0e11, 0.3, 2.0e11, 0.3).Status,
                "r_i", "interface pressure");
         Named (Thin_Wall_Membrane_Stresses (1.0, 0.5, 0.0, Cylinder.Tube, Closed).Status, "t", "membrane");
         Named (Thick_Cylinder_Bore_Check (1.0, 0.0, 0.05, 0.1, 0.3, 0.0, Closed).Status, "Sy", "bore");
         Named (Compound_Cylinder_Stresses (0.0, 1.0, 0.0, 0.05, 0.075, 0.1, 2.0e11, 0.3, 2.0e11, 0.3, 0.2).Status,
                "r", "compound");
         Named (External.External_Collapse_Long (0.0, 0.3, 0.01, 1.0).Status, "e", "collapse long");
         Named (External.External_Collapse_Finite (2.0e11, 0.3, 0.01, 1.0, 0.0).Status, "length", "collapse finite");
         Named (External.External_Collapse (2.0e11, 0.7, 0.01, 1.0, 1.0).Status, "nu", "collapse");
         Named (External.External_Strain_Factor (0.3, 1.0, 2.0, 1.0).Status, "t", "strain factor");
      end;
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
   --  Settings: the cases of spec/config_cases.tsv, the defaults of spec/constants.tsv

   package RS renames Ricemath_Pressure.Settings;
   use type RS.Settings;
   use type RS.Config_Kind;

   function Unescape (Text : String) return String is
      Result : Ada.Strings.Unbounded.Unbounded_String;
      I      : Positive := Text'First;
   begin
      while I <= Text'Last loop
         if Text (I) = '\' and then I < Text'Last and then Text (I + 1) in 'n' | 'r' | 't' then
            Ada.Strings.Unbounded.Append
              (Result, (case Text (I + 1) is when 'n' => ASCII.LF, when 'r' => ASCII.CR, when others => ASCII.HT));
            I := I + 2;
         else
            Ada.Strings.Unbounded.Append (Result, Text (I));
            I := I + 1;
         end if;
      end loop;
      return Ada.Strings.Unbounded.To_String (Result);
   end Unescape;

   function Same_Words (A, B : String) return Boolean is
      function Squash (T : String) return String is
         R : String (1 .. T'Length);
         N : Natural := 0;
      begin
         for C of T loop
            if C /= ' ' and then C /= '_' then
               N := N + 1;
               R (N) := Ada.Characters.Handling.To_Lower (C);
            end if;
         end loop;
         return R (1 .. N);
      end Squash;
   begin
      return Squash (A) = Squash (B);
   end Same_Words;

   procedure Config_Cases (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      File  : Ada.Text_IO.File_Type;
      Count : Natural := 0;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, "../spec/config_cases.tsv");
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line   : constant String :=
              Ada.Strings.Unbounded.To_String (Ada.Text_IO.Unbounded_IO.Get_Line (File));
         begin
            if Line'Length > 0 and then Line (Line'First) /= '#' then
               declare
                  F      : constant String_Vectors.Vector := Split (Line, ASCII.HT);
                  Id     : constant String := F (1);
                  Words  : constant String_Vectors.Vector := Split (F (4), ' ');
                  Item   : RS.Settings := RS.Defaults;
                  Result : RS.Apply_Result;
               begin
                  Count := Count + 1;
                  if F (2) = "yaml" then
                     RS.Apply_Yaml (Item, Unescape (F (3)), Result);
                  else
                     RS.Apply_Env_Text (Item, Unescape (F (3)), Result);
                  end if;
                  if Words (1) = "ok" then
                     Assert (Result.Status.Status = Ok, Id & ": expected ok, got " & RS.Image (Result.Error.Kind));
                     Assert (Result.Applied = Natural'Value (Words (2)), Id & ": applied count");
                  else
                     Assert (Same_Words (RS.Image (Result.Error.Kind), Words (2)),
                             Id & ": kind " & RS.Image (Result.Error.Kind));
                     Assert (Result.Error.Line = Natural'Value (Words (3)),
                             Id & ": line" & Natural'Image (Result.Error.Line));
                     Assert (Result.Status.Status = Bad_Setting, Id & ": status");
                  end if;
                  if Natural (F.Length) >= 5 and then F (5) /= "" then
                     for Part of Split (F (5), ';') loop
                        declare
                           Pair  : constant String_Vectors.Vector := Split (Part, '=');
                           Val   : constant String_Vectors.Vector := Split (Pair (2), ' ');
                           Got   : constant Measured_Result := RS.Get (Item, Pair (1));
                           Sd    : constant Measured_Result := RS.Get (Item, Pair (1) & "_sd");
                        begin
                           Assert (Close (Got.Item.Value, Real'Value (Val (1))), Id & ": value of " & Pair (1));
                           Assert (Close (Sd.Item.Value, Real'Value (Val (2))), Id & ": sd of " & Pair (1));
                        end;
                     end loop;
                  end if;
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      Assert (Count >= 40, "case count" & Natural'Image (Count));
   end Config_Cases;

   procedure Settings_Defaults (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      File  : Ada.Text_IO.File_Type;
      First : Boolean := True;
      Item  : constant RS.Settings := RS.Defaults;
      Count : Natural := 0;
      Again : RS.Settings;
      Result : RS.Apply_Result;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, "../spec/constants.tsv");
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            F : constant String_Vectors.Vector :=
              Split (Ada.Strings.Unbounded.To_String (Ada.Text_IO.Unbounded_IO.Get_Line (File)), ASCII.HT);
         begin
            if First then
               First := False;
            elsif Natural (F.Length) >= 4 then
               Count := Count + 1;
               declare
                  Key : constant String := "constants." & F (2);
               begin
                  Assert (RS.Get (Item, Key).Item.Value = Real'Value (F (3)), Key & " value");
                  Assert (RS.Get (Item, Key & "_sd").Item.Value = Real'Value (F (4)), Key & " sd");
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      Assert (Count = 6, "constants rows");
      Assert (RS.Validate (Item).Status = Ok, "defaults are valid");
      --  Written text gives the same settings back, also for a changed value.
      RS.From_Yaml (RS.Yaml (Item), Again, Result);
      Assert (Result.Status.Status = Ok and then Again = Item, "yaml round trip of the defaults");
      declare
         Changed : RS.Settings := Item;
      begin
         RS.Set (Changed, "constants.speed_of_light", (Value => 3.0e8, Std_Dev => 1.0), Result);
         Assert (Result.Status.Status = Ok, "set");
         RS.From_Yaml (RS.Yaml (Changed), Again, Result);
         Assert (Again = Changed and then Again /= Item, "yaml round trip of a changed value");
         RS.Set (Changed, "constants.speed_of_light", Exact (-1.0), Result);
         Assert (Result.Status.Status = Bad_Setting and then Result.Error.Kind = RS.Out_Of_Range, "set out of range");
         Assert (RS.Describe (Item) /= "", "describe");
      end;
      declare
         Env : RS.Settings := Item;
         Used : Boolean;
      begin
         RS.Apply_Env_Var (Env, "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT", "3e8", Used, Result);
         Assert (Used and then Result.Status.Status = Ok and then Env.Constants.Speed_Of_Light.Value = 3.0e8, "env var");
         RS.Apply_Env_Var (Env, "PATH", "/usr/bin", Used, Result);
         Assert (not Used, "env var of another program");
         RS.Set_Default (Env);
         Assert (RS.Default = Env, "set default");
         RS.Set_Default (Item);
      end;
   end Settings_Defaults;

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
                        Len  : constant Natural := Base'Length;
                     begin
                        --  Plain, uncertain and batch forms are counted by their full names.
                        declare
                           Stem : constant String := Base (Base'First .. Base'First + Len - 1);
                        begin
                        if Len > 0
                          and then (Stem'Length < 9
                                    or else Stem (Stem'First .. Stem'First + 8) /= "settings_")
                        then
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


   --  The modules of src/ that the port has not reached yet (one list; remove a module here
   --  when its last function is ported).
   Open_Modules : constant String := " ";

   --  The module of a function: the file of src/ that has "pub fn <name>(".
   function Module_Of (Full_Name : String) return String is
      --  The macros of src/ write the _u and _propagate forms, so look for the plain name.
      Name : constant String :=
        (if Full_Name'Length > 10
           and then Full_Name (Full_Name'Last - 9 .. Full_Name'Last) = "_propagate"
         then Full_Name (Full_Name'First .. Full_Name'Last - 10)
         elsif Full_Name'Length > 2 and then Full_Name (Full_Name'Last - 1 .. Full_Name'Last) = "_u"
         then Full_Name (Full_Name'First .. Full_Name'Last - 2)
         elsif Full_Name'Length > 6 and then Full_Name (Full_Name'Last - 5 .. Full_Name'Last) = "_batch"
         then Full_Name (Full_Name'First .. Full_Name'Last - 6)
         else Full_Name);
      Search : Ada.Directories.Search_Type;
      Dir    : Ada.Directories.Directory_Entry_Type;
      Found  : Ada.Strings.Unbounded.Unbounded_String;
   begin
      Ada.Directories.Start_Search (Search, "../src", "*.rs");
      while Ada.Directories.More_Entries (Search) loop
         Ada.Directories.Get_Next_Entry (Search, Dir);
         declare
            File : Ada.Text_IO.File_Type;
         begin
            Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Ada.Directories.Full_Name (Dir));
            while not Ada.Text_IO.End_Of_File (File) loop
               if Ada.Strings.Fixed.Index (Ada.Text_IO.Get_Line (File), "pub fn " & Name & "(") > 0
               then
                  Found := Ada.Strings.Unbounded.To_Unbounded_String
                    (Ada.Directories.Base_Name (Ada.Directories.Simple_Name (Dir)));
               end if;
            end loop;
            Ada.Text_IO.Close (File);
         end;
      end loop;
      Ada.Directories.End_Search (Search);
      Assert (Ada.Strings.Unbounded.Length (Found) > 0, Name & " is in no module of src/");
      return Ada.Strings.Unbounded.To_String (Found);
   end Module_Of;

   --  The name of a function without its _u or _propagate ending (the Rust source has the
   --  forms in a macro, so the module is found by the plain name).
   function Stem_Of (Name : String) return String is
     (if Name'Length > 10 and then Name (Name'Last - 9 .. Name'Last) = "_propagate"
      then Name (Name'First .. Name'Last - 10)
      elsif Name'Length > 2 and then Name (Name'Last - 1 .. Name'Last) = "_u"
      then Name (Name'First .. Name'Last - 2)
      elsif Name'Length > 6 and then Name (Name'Last - 5 .. Name'Last) = "_batch"
      then Name (Name'First .. Name'Last - 6)
      else Name);

   --  The functions that the Ada package specifications declare (lower case names).
   function Ada_Names return String_Sets.Set is
      Result : String_Sets.Set;
      Search : Ada.Directories.Search_Type;
      Dir    : Ada.Directories.Directory_Entry_Type;
   begin
      Ada.Directories.Start_Search (Search, "src", "*.ads");
      while Ada.Directories.More_Entries (Search) loop
         Ada.Directories.Get_Next_Entry (Search, Dir);
         declare
            File : Ada.Text_IO.File_Type;
         begin
            Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Ada.Directories.Full_Name (Dir));
            while not Ada.Text_IO.End_Of_File (File) loop
               declare
                  Line  : constant String :=
                    Ada.Strings.Fixed.Trim
                      (Ada.Strings.Unbounded.To_String (Ada.Text_IO.Unbounded_IO.Get_Line (File)),
                       Ada.Strings.Left);
                  Is_Procedure : constant Boolean := Line'Length > 10
                    and then Line (Line'First .. Line'First + 9) = "procedure ";
                  Start : constant Positive := Line'First + (if Is_Procedure then 10 else 9);
                  Last  : Natural := Start - 1;
               begin
                  if Is_Procedure or else
                    (Line'Length > 9 and then Line (Line'First .. Line'First + 8) = "function ")
                  then
                     while Last < Line'Last
                       and then Line (Last + 1) in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_'
                     loop
                        Last := Last + 1;
                     end loop;
                     Result.Include (Ada.Characters.Handling.To_Lower (Line (Start .. Last)));
                  end if;
               end;
            end loop;
            Ada.Text_IO.Close (File);
         end;
      end loop;
      Ada.Directories.End_Search (Search);
      return Result;
   end Ada_Names;

   function Modules_Of (Names : String_Sets.Set) return String_Sets.Set is
      Result : String_Sets.Set;
   begin
      for Item of Names loop
         Result.Include (Module_Of (Stem_Of (Item)));
      end loop;
      return Result;
   end Modules_Of;

   procedure Coverage (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Wanted : constant String_Sets.Set := Header_Names;
      Have   : constant String_Sets.Set := Ada_Names;
      Open   : Ada.Strings.Unbounded.Unbounded_String;
      Open_N : Natural := 0;
   begin
      Assert (not Wanted.Is_Empty, "no function found in the C header");
      for Item of Wanted loop
         if not Have.Contains (Item) then
            Open_N := Open_N + 1;
            Ada.Strings.Unbounded.Append (Open, " " & Item);
         end if;
      end loop;
      Ada.Text_IO.Put_Line
        (Natural'Image (Natural (Have.Length)) & " of" & Natural'Image (Natural (Wanted.Length))
         & " functions ported; open:" & Ada.Strings.Unbounded.To_String (Open));
      --  A function of a module that is not on the open list must be there, and a module on
      --  the open list must not be complete.
      declare
         Missing : Ada.Strings.Unbounded.Unbounded_String;
         Complete : Ada.Strings.Unbounded.Unbounded_String;
      begin
         for Module of Modules_Of (Wanted) loop
            declare
               Is_Open : constant Boolean :=
                 Ada.Strings.Fixed.Index (Open_Modules, " " & Module & " ") > 0;
               Absent  : Natural := 0;
            begin
               for Item of Wanted loop
                  if Module_Of (Stem_Of (Item)) = Module and then not Have.Contains (Item) then
                     Absent := Absent + 1;
                     if not Is_Open then
                        Ada.Strings.Unbounded.Append (Missing, " " & Item);
                     end if;
                  end if;
               end loop;
               if Is_Open and then Absent = 0 then
                  Ada.Strings.Unbounded.Append (Complete, " " & Module);
               end if;
            end;
         end loop;
         Assert (Ada.Strings.Unbounded.Length (Missing) = 0,
                 "not ported:" & Ada.Strings.Unbounded.To_String (Missing));
         Assert (Ada.Strings.Unbounded.Length (Complete) = 0,
                 "complete module on the open list:" & Ada.Strings.Unbounded.To_String (Complete));
      end;
   end Coverage;

   ---------------------------------------------------------------------------
   --  Limit and piping: one invalid input for each function, the length limit, zero roots

   procedure Invalid_Limit_Piping (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      NaN : constant Real := Not_A_Number;

      procedure Check (Status : Outcome; Argument : String; Where : String) is
      begin
         Assert (Status.Status = Out_Of_Range, Where & ": want Out_Of_Range, got " & Image (Status));
         Assert (Names.To_String (Status.Argument) = Argument,
                 Where & ": want argument " & Argument & ", got " & Names.To_String (Status.Argument));
      end Check;
   begin
      Check (Limit.Largest_Unsupported_Length (0.0, 200.0e9, 0.3, 0.01, 1.0, 2.0).Status, "p",
             "largest_unsupported_length");
      Check (Limit.Autofrettage_Pressure (2.0, 1.0, 1.5, 3.0e8, Limit.Tresca).Status, "r_o",
             "autofrettage_pressure");
      Check (Limit.Full_Yield_Pressure (0.1, 0.25, NaN, Limit.Tresca).Status, "sy",
             "full_yield_pressure");
      Check (Limit.Autofrettage_Residual_Stresses (1.0, 2.0, 1.5, 3.0e8, Limit.Tresca, 3.0).Status,
             "r", "autofrettage_residual_stresses");
      Check (Limit.Thick_Cylinder_Thermal_Stress (2.0e11, 1.2e-5, 0.9, 0.1, 0.2, 50.0, 0.1).Status,
             "nu", "thick_cylinder_thermal_stress");
      Check (Piping.Pipe_Pressure_Thickness (-1.0, 0.2, 1.0e8).Status, "p", "pipe_pressure_thickness");
      Check (Piping.Pipe_Pressure_Thickness_Simple (1.0, 0.0, 1.0e8).Status, "d_o",
             "pipe_pressure_thickness_simple");
      Check (Piping.Pipe_Pressure_From_Thickness (0.2, 0.2, 1.0e8).Status, "t",
             "pipe_pressure_from_thickness");
      Check (Piping.Pipe_Thickness_With_Allowances (1.0, -1.0).Status, "c",
             "pipe_thickness_with_allowances");
      Check (Piping.Pipe_Order_Thickness (1.0, 1.0).Status, "tol", "pipe_order_thickness");
      Check (Piping.Pipe_Bending_Stress (1.0, 1.0, 1.0, 1.0, 0.0).Status, "z", "pipe_bending_stress");
      Check (Piping.Pipe_Torsion_Stress (NaN, 1.0).Status, "m_t", "pipe_torsion_stress");
      Check (Piping.Pipe_Displacement_Stress (1.0, -1.0, 1.0).Status, "s_b",
             "pipe_displacement_stress");
      Check (Piping.Pipe_Sustained_Stress
               (1.0e6, 0.02, 0.01, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0e-3, 1.0e-5).Status,
             "t", "pipe_sustained_stress");
      Check (Piping.Pipe_Sustained_Check (1.0, 0.0).Status, "s_h", "pipe_sustained_check");
      Check (Piping.Saddle_Bending_Moments (1.0, 10.0, 1.0, 0.5, 6.0).Status, "a",
             "saddle_bending_moments");
      Check (Piping.Saddle_Longitudinal_Stress (1.0, 1.0, 0.0, 1.0).Status, "t",
             "saddle_longitudinal_stress");
      Check (Piping.Saddle_Shear_Stress (1.0, 0.0, 1.0).Status, "r", "saddle_shear_stress");
      --  The _u and _propagate forms refuse a negative standard deviation.
      declare
         P : constant Propagated_Result :=
           Piping.Pipe_Torsion_Stress_Propagate ((1.0, 1.0e-4), (-1.0, 0.0));
      begin
         Assert (P.Status.Status = Bad_Std_Dev, "negative std dev: " & Image (P.Status));
      end;
   end Invalid_Limit_Piping;

   procedure Length_Limit (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Q : constant Real := 1.5e6;
      L : constant Limit.Length_Result :=
        Limit.Largest_Unsupported_Length (Q / 2.0, 200.0e9, 0.3, 0.01, 1.0, 2.0);
   begin
      Assert (L.Status.Status = Ok and then L.Kind = Limit.Length_Value, "a length is expected");
      declare
         B : constant Real_Result :=
           External.External_Collapse_Finite (200.0e9, 0.3, 0.01, 1.0, L.Length);
      begin
         Assert (abs (B.Value - Q) < 1.0e-6 * Q, "the length does not give the pressure back");
      end;
      Assert (Limit.Largest_Unsupported_Length (1.0e3, 200.0e9, 0.3, 0.01, 1.0, 2.0).Kind
              = Limit.Any_Length, "any length is expected");
   end Length_Limit;

   procedure Zero_Roots (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      P : constant Propagated_Result :=
        Piping.Pipe_Bending_Stress_Propagate ((0.0, 0.0, 1.0, 1.0, 1.0e-4), (10.0, 0.0, 0.0, 0.0, 0.0));
      Zero_Sd : constant Propagated_Result :=
        Piping.Pipe_Bending_Stress_Propagate ((0.0, 0.0, 1.0, 1.0, 1.0e-4), (0.0, 0.0, 0.0, 0.0, 0.0));
   begin
      Assert (P.Status.Status = Unavailable, "want Unavailable at a zero root, got " & Image (P.Status));
      Assert (Zero_Sd.Status.Status = Ok and then Zero_Sd.Output.Std_Dev = 0.0,
              "exact inputs at a zero root give 0");
      Assert (Piping.Pipe_Bending_Stress (0.0, 0.0, 1.0, 1.0, 1.0e-4).Value = 0.0, "plain value 0");
   end Zero_Roots;

   ---------------------------------------------------------------------------

   overriding function Name (T : Pressure_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("ricemath_pressure");
   end Name;

   --  Given oracle rows, batch results match the scalar replay; errors preserve the prefix.
   procedure Replay_Batches (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Seen : String_Sets.Set;

      procedure Replay (Path : String) is
         File : Ada.Text_IO.File_Type;
      begin
         Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
         while not Ada.Text_IO.End_Of_File (File) loop
            declare
               F : constant String_Vectors.Vector := Split (Ada.Text_IO.Get_Line (File), ASCII.HT);
            begin
               if Natural (F.Length) >= 7 and then F (1) /= "function" then
                  declare
                     Fn : constant String := F (1);
                  begin
                     if Fn = "cylinder_thickness_hoop" then
                        declare
                           X : constant Real_Array := Numbers (F (4));
                           Want : constant Real := Real'Value (F (6));
                           Output : Real_Array (7 .. 8) := (others => -1.0);
                           Result : Batch.Batch_Result;
                           A1 : constant Real_Array (2 .. 3) := (others => X (1));
                           A2 : Real_Array (3 .. 4) := (others => X (2));
                           A3 : constant Real_Array (4 .. 5) := (others => X (3));
                           A4 : constant Real_Array (5 .. 6) := (others => X (4));
                        begin
                           Batch.Cylinder_Thickness_Hoop_Batch (A1, A2, A3, A4, Output, Result);
                           Assert (Result.Status.Status = Ok, Fn & " status");
                           Assert (Output (7) = Thickness.Cylinder_Thickness_Hoop (X (1), X (2), X (3), X (4)).Value, Fn & " scalar bits");
                           Assert (Close (Output (7), Want) and then Output (7) = Output (8), Fn & " oracle");
                           A2 (A2'Last) := -1.0;
                           Output := (others => -1.0);
                           Batch.Cylinder_Thickness_Hoop_Batch (A1, A2, A3, A4, Output, Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 1, Fn & " bad index");
                           Assert (Close (Output (7), Want) and then Output (8) = -1.0, Fn & " prefix");
                           Batch.Cylinder_Thickness_Hoop_Batch (A1, A2, A3, A4, Output (7 .. 7), Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 0, Fn & " lengths");
                           Batch.Cylinder_Thickness_Hoop_Batch
                             (A1 (A1'First .. A1'First - 1), A2 (A2'First .. A2'First - 1), A3 (A3'First .. A3'First - 1), A4 (A4'First .. A4'First - 1), Output (7 .. 6), Result);
                           Assert (Result.Status.Status = Ok, Fn & " empty");
                           Seen.Include (Fn);
                        end;
                     elsif Fn = "cylinder_pressure_hoop" then
                        declare
                           X : constant Real_Array := Numbers (F (4));
                           Want : constant Real := Real'Value (F (6));
                           Output : Real_Array (7 .. 8) := (others => -1.0);
                           Result : Batch.Batch_Result;
                           A1 : constant Real_Array (2 .. 3) := (others => X (1));
                           A2 : Real_Array (3 .. 4) := (others => X (2));
                           A3 : constant Real_Array (4 .. 5) := (others => X (3));
                           A4 : constant Real_Array (5 .. 6) := (others => X (4));
                        begin
                           Batch.Cylinder_Pressure_Hoop_Batch (A1, A2, A3, A4, Output, Result);
                           Assert (Result.Status.Status = Ok, Fn & " status");
                           Assert (Output (7) = Thickness.Cylinder_Pressure_Hoop (X (1), X (2), X (3), X (4)).Value, Fn & " scalar bits");
                           Assert (Close (Output (7), Want) and then Output (7) = Output (8), Fn & " oracle");
                           A2 (A2'Last) := -1.0;
                           Output := (others => -1.0);
                           Batch.Cylinder_Pressure_Hoop_Batch (A1, A2, A3, A4, Output, Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 1, Fn & " bad index");
                           Assert (Close (Output (7), Want) and then Output (8) = -1.0, Fn & " prefix");
                           Batch.Cylinder_Pressure_Hoop_Batch (A1, A2, A3, A4, Output (7 .. 7), Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 0, Fn & " lengths");
                           Batch.Cylinder_Pressure_Hoop_Batch
                             (A1 (A1'First .. A1'First - 1), A2 (A2'First .. A2'First - 1), A3 (A3'First .. A3'First - 1), A4 (A4'First .. A4'First - 1), Output (7 .. 6), Result);
                           Assert (Result.Status.Status = Ok, Fn & " empty");
                           Seen.Include (Fn);
                        end;
                     elsif Fn = "pipe_pressure_thickness" then
                        declare
                           X : constant Real_Array := Numbers (F (4));
                           Want : constant Real := Real'Value (F (6));
                           Output : Real_Array (7 .. 8) := (others => -1.0);
                           Result : Batch.Batch_Result;
                           A1 : constant Real_Array (2 .. 3) := (others => X (1));
                           A2 : Real_Array (3 .. 4) := (others => X (2));
                           A3 : constant Real_Array (4 .. 5) := (others => X (3));
                        begin
                           Batch.Pipe_Pressure_Thickness_Batch (A1, A2, A3, Output, Result);
                           Assert (Result.Status.Status = Ok, Fn & " status");
                           Assert (Output (7) = Piping.Pipe_Pressure_Thickness (X (1), X (2), X (3)).Value, Fn & " scalar bits");
                           Assert (Close (Output (7), Want) and then Output (7) = Output (8), Fn & " oracle");
                           A2 (A2'Last) := -1.0;
                           Output := (others => -1.0);
                           Batch.Pipe_Pressure_Thickness_Batch (A1, A2, A3, Output, Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 1, Fn & " bad index");
                           Assert (Close (Output (7), Want) and then Output (8) = -1.0, Fn & " prefix");
                           Batch.Pipe_Pressure_Thickness_Batch (A1, A2, A3, Output (7 .. 7), Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 0, Fn & " lengths");
                           Batch.Pipe_Pressure_Thickness_Batch
                             (A1 (A1'First .. A1'First - 1), A2 (A2'First .. A2'First - 1), A3 (A3'First .. A3'First - 1), Output (7 .. 6), Result);
                           Assert (Result.Status.Status = Ok, Fn & " empty");
                           Seen.Include (Fn);
                        end;
                     elsif Fn = "pipe_pressure_thickness_simple" then
                        declare
                           X : constant Real_Array := Numbers (F (4));
                           Want : constant Real := Real'Value (F (6));
                           Output : Real_Array (7 .. 8) := (others => -1.0);
                           Result : Batch.Batch_Result;
                           A1 : constant Real_Array (2 .. 3) := (others => X (1));
                           A2 : Real_Array (3 .. 4) := (others => X (2));
                           A3 : constant Real_Array (4 .. 5) := (others => X (3));
                        begin
                           Batch.Pipe_Pressure_Thickness_Simple_Batch (A1, A2, A3, Output, Result);
                           Assert (Result.Status.Status = Ok, Fn & " status");
                           Assert (Output (7) = Piping.Pipe_Pressure_Thickness_Simple (X (1), X (2), X (3)).Value, Fn & " scalar bits");
                           Assert (Close (Output (7), Want) and then Output (7) = Output (8), Fn & " oracle");
                           A2 (A2'Last) := -1.0;
                           Output := (others => -1.0);
                           Batch.Pipe_Pressure_Thickness_Simple_Batch (A1, A2, A3, Output, Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 1, Fn & " bad index");
                           Assert (Close (Output (7), Want) and then Output (8) = -1.0, Fn & " prefix");
                           Batch.Pipe_Pressure_Thickness_Simple_Batch (A1, A2, A3, Output (7 .. 7), Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 0, Fn & " lengths");
                           Batch.Pipe_Pressure_Thickness_Simple_Batch
                             (A1 (A1'First .. A1'First - 1), A2 (A2'First .. A2'First - 1), A3 (A3'First .. A3'First - 1), Output (7 .. 6), Result);
                           Assert (Result.Status.Status = Ok, Fn & " empty");
                           Seen.Include (Fn);
                        end;
                     elsif Fn = "pipe_bending_stress" then
                        declare
                           X : constant Real_Array := Numbers (F (4));
                           Want : constant Real := Real'Value (F (6));
                           Output : Real_Array (7 .. 8) := (others => -1.0);
                           Result : Batch.Batch_Result;
                           A1 : constant Real_Array (2 .. 3) := (others => X (1));
                           A2 : constant Real_Array (3 .. 4) := (others => X (2));
                           A3 : constant Real_Array (4 .. 5) := (others => X (3));
                           A4 : constant Real_Array (5 .. 6) := (others => X (4));
                           A5 : Real_Array (6 .. 7) := (others => X (5));
                        begin
                           Batch.Pipe_Bending_Stress_Batch (A1, A2, A3, A4, A5, Output, Result);
                           Assert (Result.Status.Status = Ok, Fn & " status");
                           Assert (Output (7) = Piping.Pipe_Bending_Stress (X (1), X (2), X (3), X (4), X (5)).Value, Fn & " scalar bits");
                           Assert (Close (Output (7), Want) and then Output (7) = Output (8), Fn & " oracle");
                           A5 (A5'Last) := -1.0;
                           Output := (others => -1.0);
                           Batch.Pipe_Bending_Stress_Batch (A1, A2, A3, A4, A5, Output, Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 1, Fn & " bad index");
                           Assert (Close (Output (7), Want) and then Output (8) = -1.0, Fn & " prefix");
                           Batch.Pipe_Bending_Stress_Batch (A1, A2, A3, A4, A5, Output (7 .. 7), Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 0, Fn & " lengths");
                           Batch.Pipe_Bending_Stress_Batch
                             (A1 (A1'First .. A1'First - 1), A2 (A2'First .. A2'First - 1), A3 (A3'First .. A3'First - 1), A4 (A4'First .. A4'First - 1), A5 (A5'First .. A5'First - 1), Output (7 .. 6), Result);
                           Assert (Result.Status.Status = Ok, Fn & " empty");
                           Seen.Include (Fn);
                        end;
                     elsif Fn = "pipe_displacement_stress" then
                        declare
                           X : constant Real_Array := Numbers (F (4));
                           Want : constant Real := Real'Value (F (6));
                           Output : Real_Array (7 .. 8) := (others => -1.0);
                           Result : Batch.Batch_Result;
                           A1 : constant Real_Array (2 .. 3) := (others => X (1));
                           A2 : Real_Array (3 .. 4) := (others => X (2));
                           A3 : constant Real_Array (4 .. 5) := (others => X (3));
                        begin
                           Batch.Pipe_Displacement_Stress_Batch (A1, A2, A3, Output, Result);
                           Assert (Result.Status.Status = Ok, Fn & " status");
                           Assert (Output (7) = Piping.Pipe_Displacement_Stress (X (1), X (2), X (3)).Value, Fn & " scalar bits");
                           Assert (Close (Output (7), Want) and then Output (7) = Output (8), Fn & " oracle");
                           A2 (A2'Last) := -1.0;
                           Output := (others => -1.0);
                           Batch.Pipe_Displacement_Stress_Batch (A1, A2, A3, Output, Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 1, Fn & " bad index");
                           Assert (Close (Output (7), Want) and then Output (8) = -1.0, Fn & " prefix");
                           Batch.Pipe_Displacement_Stress_Batch (A1, A2, A3, Output (7 .. 7), Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 0, Fn & " lengths");
                           Batch.Pipe_Displacement_Stress_Batch
                             (A1 (A1'First .. A1'First - 1), A2 (A2'First .. A2'First - 1), A3 (A3'First .. A3'First - 1), Output (7 .. 6), Result);
                           Assert (Result.Status.Status = Ok, Fn & " empty");
                           Seen.Include (Fn);
                        end;
                     elsif Fn = "saddle_shear_stress" then
                        declare
                           X : constant Real_Array := Numbers (F (4));
                           Want : constant Real := Real'Value (F (6));
                           Output : Real_Array (7 .. 8) := (others => -1.0);
                           Result : Batch.Batch_Result;
                           A1 : constant Real_Array (2 .. 3) := (others => X (1));
                           A2 : Real_Array (3 .. 4) := (others => X (2));
                           A3 : constant Real_Array (4 .. 5) := (others => X (3));
                        begin
                           Batch.Saddle_Shear_Stress_Batch (A1, A2, A3, Output, Result);
                           Assert (Result.Status.Status = Ok, Fn & " status");
                           Assert (Output (7) = Piping.Saddle_Shear_Stress (X (1), X (2), X (3)).Value, Fn & " scalar bits");
                           Assert (Close (Output (7), Want) and then Output (7) = Output (8), Fn & " oracle");
                           A2 (A2'Last) := -1.0;
                           Output := (others => -1.0);
                           Batch.Saddle_Shear_Stress_Batch (A1, A2, A3, Output, Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 1, Fn & " bad index");
                           Assert (Close (Output (7), Want) and then Output (8) = -1.0, Fn & " prefix");
                           Batch.Saddle_Shear_Stress_Batch (A1, A2, A3, Output (7 .. 7), Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 0, Fn & " lengths");
                           Batch.Saddle_Shear_Stress_Batch
                             (A1 (A1'First .. A1'First - 1), A2 (A2'First .. A2'First - 1), A3 (A3'First .. A3'First - 1), Output (7 .. 6), Result);
                           Assert (Result.Status.Status = Ok, Fn & " empty");
                           Seen.Include (Fn);
                        end;
                     elsif Fn = "saddle_longitudinal_stress" then
                        declare
                           X : constant Real_Array := Numbers (F (4));
                           Want : constant Real := Real'Value (F (6));
                           Output : Real_Array (7 .. 8) := (others => -1.0);
                           Result : Batch.Batch_Result;
                           A1 : constant Real_Array (2 .. 3) := (others => X (1));
                           A2 : Real_Array (3 .. 4) := (others => X (2));
                           A3 : constant Real_Array (4 .. 5) := (others => X (3));
                           A4 : constant Real_Array (5 .. 6) := (others => X (4));
                        begin
                           Batch.Saddle_Longitudinal_Stress_Batch (A1, A2, A3, A4, Output, Result);
                           Assert (Result.Status.Status = Ok, Fn & " status");
                           Assert (Output (7) = Piping.Saddle_Longitudinal_Stress (X (1), X (2), X (3), X (4)).Value, Fn & " scalar bits");
                           Assert (Close (Output (7), Want) and then Output (7) = Output (8), Fn & " oracle");
                           A2 (A2'Last) := -1.0;
                           Output := (others => -1.0);
                           Batch.Saddle_Longitudinal_Stress_Batch (A1, A2, A3, A4, Output, Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 1, Fn & " bad index");
                           Assert (Close (Output (7), Want) and then Output (8) = -1.0, Fn & " prefix");
                           Batch.Saddle_Longitudinal_Stress_Batch (A1, A2, A3, A4, Output (7 .. 7), Result);
                           Assert (Result.Status.Status /= Ok and then Result.Bad_Index = 0, Fn & " lengths");
                           Batch.Saddle_Longitudinal_Stress_Batch
                             (A1 (A1'First .. A1'First - 1), A2 (A2'First .. A2'First - 1), A3 (A3'First .. A3'First - 1), A4 (A4'First .. A4'First - 1), Output (7 .. 6), Result);
                           Assert (Result.Status.Status = Ok, Fn & " empty");
                           Seen.Include (Fn);
                        end;
                     end if;
                  end;
               end if;
            end;
         end loop;
         Ada.Text_IO.Close (File);
      end Replay;
   begin
      Replay ("../tests/data/thickness.tsv");
      Replay ("../tests/data/piping.tsv");
      Assert (Natural (Seen.Length) = 8, "all eight batches replayed");
   end Replay_Batches;

   --  Given generated settings pins, the text and its fingerprint match the core.
   procedure Settings_Parity (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      use type Interfaces.Unsigned_64;
      File : Ada.Text_IO.File_Type;
      Item : RS.Settings := RS.Defaults;
      Result : RS.Apply_Result;
      Pins : Natural := 0;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, "../tests/data/plain_api.tsv");
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            F : constant String_Vectors.Vector := Split (Ada.Text_IO.Get_Line (File), ASCII.HT);
         begin
            if F (1) = "Settings::DEFAULT.fingerprint()" then
               Assert (RS.Fingerprint (Item) = Interfaces.Unsigned_64'Value (F (2)), "fingerprint pin");
               Pins := Pins + 1;
            elsif F (1) = "Settings::DEFAULT.yaml().to_string()" then
               declare
                  Quoted : constant String := F (2);
               begin
                  Assert (RS.Yaml (Item) = Unescape (Quoted (Quoted'First + 1 .. Quoted'Last - 1)), "yaml pin");
                  Pins := Pins + 1;
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      Assert (Pins = 2, "settings pins read");
      --  The generated metadata is the Ada form of the C info count and fields.
      Pins := 0;
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, "../spec/settings.tsv");
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            F : constant String_Vectors.Vector := Split (Ada.Text_IO.Get_Line (File), ASCII.HT);
         begin
            if F (1) /= "key" then
               Pins := Pins + 1;
               Assert (Settings_Data.Info_Key (Pins) = F (1), "info key");
               Assert (Settings_Data.Info_Unit (Pins) = (if F (5) = "-" then "" else F (5)), "info unit");
               Assert (Settings_Data.Info_Citation (Pins) = F (8), "info citation");
               Assert (Settings_Data.Info_Locator (Pins) = (if F (9) = "-" then "" else F (9)), "info locator");
               Assert (Settings_Data.Info_Exact (Pins) = (F (4) = "0"), "info exact");
               Assert (Settings_Data.Info_Text (Pins) = F (10), "info text");
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      Assert (Pins = Settings_Data.Info_Count, "info count");
      RS.Set_Fraction (Item, "constants.speed_of_light", 1, 3, Result);
      Assert (Result.Status.Status = Ok and then RS.Get (Item, "constants.speed_of_light").Item = Exact (1.0 / 3.0),
              "set fraction");
      declare
         Again : RS.Settings;
      begin
         RS.From_Yaml (RS.Yaml (Item), Again, Result);
         Assert (Result.Status.Status = Ok and then Again = Item, "fraction yaml round trip");
         Assert (Ada.Strings.Fixed.Index (RS.Yaml (Item), "1/3") > 0, "fraction written as ratio");
      end;
      declare
         Saved : constant RS.Settings := Item;
      begin
         RS.Set_Fraction (Item, "constants.speed_of_light", 1, 0, Result);
         Assert (Result.Error.Kind = RS.Bad_Number and then Item = Saved, "fraction rollback");
         RS.Set_Fraction (Item, "constants.speed_of_light", Long_Long_Integer'First, 1, Result);
         Assert (Result.Error.Kind = RS.Bad_Number and then Item = Saved, "minimum integer refused");
         RS.Set_Fraction (Item, "constants.speed_of_light", 1, 9_007_199_254_740_993, Result);
         Assert (Result.Error.Kind = RS.Bad_Number and then Item = Saved, "large denominator refused");
         RS.Set_Fraction (Item, "unknown", 1, 3, Result);
         Assert (Result.Error.Kind = RS.Unknown_Key and then Item = Saved, "fraction unknown key");
         RS.Set_Fraction (Item, "constants.speed_of_light", -1, 3, Result);
         Assert (Result.Error.Kind = RS.Out_Of_Range and then Item = Saved, "fraction range");
         Assert (RS.Fingerprint (Item) /= RS.Fingerprint (RS.Defaults), "changed fingerprint");
         RS.Set_Named (Item, "constants", "codata2022", Result);
         Assert (Result.Status.Status = Ok and then Item = RS.Defaults, "named set");
         RS.Set_Named (Item, "constants", "unknown", Result);
         Assert (Result.Error.Kind = RS.Unknown_Set and then Item = RS.Defaults, "unknown set rollback");
      end;
   end Settings_Parity;

   overriding procedure Register_Tests (T : in out Pressure_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Replay_Cylinder'Access, "replay of tests/data/cylinder.tsv");
      Register_Routine (T, Overflow_Keeps_Sd'Access, "uncertainty overflow keeps a finite result");
      Register_Routine (T, Replay_Rest'Access, "replay of the other cylinder and external rows");
      Register_Routine (T, Replay_Thickness'Access, "replay of tests/data/thickness.tsv");
      Register_Routine (T, Thickness_Invalid'Access, "invalid input of each thickness function");
      Register_Routine (T, Invalid_Input'Access, "invalid input of each function");
      Register_Routine (T, Invalid_Limit_Piping'Access, "invalid input of limit and piping");
      Register_Routine (T, Length_Limit'Access, "largest unsupported length");
      Register_Routine (T, Zero_Roots'Access, "zero square root is unavailable");
      Register_Routine (T, Uncertain_Rules'Access, "rules of uncertain numbers");
      Register_Routine (T, Config_Cases'Access, "replay of spec/config_cases.tsv");
      Register_Routine (T, Settings_Defaults'Access, "settings: defaults, yaml, env, default");
      Register_Routine (T, Replay_Batches'Access, "replay of all eight batches");
      Register_Routine (T, Settings_Parity'Access, "settings parity pins and fractions");
      Register_Routine (T, Coverage'Access, "coverage of the C header");
   end Register_Tests;

end Pressure_Tests;
