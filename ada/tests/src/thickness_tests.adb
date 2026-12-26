with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases.Registration;
with Ricemath_Pressure.Thickness;

package body Thickness_Tests is

   use AUnit.Assertions;
   use Ada.Strings.Unbounded;

   package T is new Ricemath_Pressure.Thickness (Long_Float);
   use type Ricemath_Pressure.Status;

   type Real_Array is array (Positive range <>) of Long_Float;

   Data_File : constant String := "../tests/data/thickness.tsv";
   Header    : constant String := "../capi/include/ricemath_pressure.h";

   Ported : constant array (1 .. 6) of access constant String :=
     [new String'("cylinder_thickness_hoop"),
      new String'("cylinder_pressure_hoop"),
      new String'("cylinder_thickness_axial"),
      new String'("cylinder_pressure_axial"),
      new String'("sphere_thickness"),
      new String'("sphere_pressure")];

   function Call
     (Fn : String; A : Real_Array) return T.Result;

   --  Split Line on Sep; return the Index-th field (1-based).
   function Field (Line : String; Index : Positive; Sep : Character)
     return String
   is
      First : Positive := Line'First;
      N     : Positive := 1;
   begin
      for I in Line'Range loop
         if Line (I) = Sep then
            if N = Index then
               return Line (First .. I - 1);
            end if;
            N := N + 1;
            First := I + 1;
         end if;
      end loop;
      if N = Index then
         return Line (First .. Line'Last);
      end if;
      return "";
   end Field;

   function Call (Fn : String; A : Real_Array) return T.Result is
   begin
      if Fn = "cylinder_thickness_hoop" then
         return T.Cylinder_Thickness_Hoop (A (1), A (2), A (3), A (4));
      elsif Fn = "cylinder_pressure_hoop" then
         return T.Cylinder_Pressure_Hoop (A (1), A (2), A (3), A (4));
      elsif Fn = "cylinder_thickness_axial" then
         return T.Cylinder_Thickness_Axial (A (1), A (2), A (3), A (4));
      elsif Fn = "cylinder_pressure_axial" then
         return T.Cylinder_Pressure_Axial (A (1), A (2), A (3), A (4));
      elsif Fn = "sphere_thickness" then
         return T.Sphere_Thickness (A (1), A (2), A (3), A (4));
      else
         return T.Sphere_Pressure (A (1), A (2), A (3), A (4));
      end if;
   end Call;

   function Is_Ported (Fn : String) return Boolean is
   begin
      for P of Ported loop
         if P.all = Fn then
            return True;
         end if;
      end loop;
      return False;
   end Is_Ported;

   procedure Test_Replay (Object : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (Object);
      File  : Ada.Text_IO.File_Type;
      Rows  : Natural := 0;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Data_File);
      declare
         Head : constant String := Ada.Text_IO.Get_Line (File);
         pragma Unreferenced (Head);
      begin
         null;
      end;
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line : constant String := Ada.Text_IO.Get_Line (File);
            Fn   : constant String := Field (Line, 1, ASCII.HT);
         begin
            if Is_Ported (Fn) then
               declare
                  Inputs : constant String := Field (Line, 4, ASCII.HT);
                  Want   : constant Long_Float :=
                    Long_Float'Value (Field (Line, 6, ASCII.HT));
                  A      : Real_Array (1 .. 4);
               begin
                  for K in A'Range loop
                    A (K) := Long_Float'Value (Field (Inputs, K, ';'));
                  end loop;
                  declare
                     R : constant T.Result := Call (Fn, A);
                  begin
                     Assert (R.State = Ricemath_Pressure.Ok,
                             Fn & ": status not Ok");
                     Assert (abs (R.Value - Want) <= 1.0E-12 * abs Want,
                             Fn & ": value differs from reference");
                  end;
                  Rows := Rows + 1;
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      Assert (Rows >= 6, "too few reference rows replayed");
   end Test_Replay;

   procedure Test_Invalid (Object : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (Object);
      Bad : constant Long_Float := -1.0;
      NaN : constant Long_Float := Long_Float'Last * 2.0;
      pragma Unreferenced (NaN);
   begin
      for P of Ported loop
         declare
            Good : constant Real_Array (1 .. 4) :=
              [1.0E6, 0.5, 138.0E6, 0.85];
            A    : Real_Array (1 .. 4) := Good;
            R    : T.Result;
         begin
            for K in 1 .. 4 loop
               A := Good;
               A (K) := Bad;
               R := Call (P.all, A);
               Assert (R.State = Ricemath_Pressure.Out_Of_Range,
                       P.all & ": bad input not reported");
               Assert (Ada.Strings.Fixed.Trim (R.Argument,
                         Ada.Strings.Both) /= "",
                       P.all & ": no argument name");
            end loop;
         end;
      end loop;
      --  p >= s e is impossible for the hoop formula.
      Assert (T.Cylinder_Thickness_Hoop (1.0E9, 0.5, 138.0E6, 0.85).State
              = Ricemath_Pressure.Out_Of_Range, "hoop p >= s e");
   end Test_Invalid;

   --  Read the names of the functions from the C header. Fail when none is
   --  found, and when a ported function is not in the header.
   procedure Test_Coverage (Object : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (Object);
      File  : Ada.Text_IO.File_Type;
      Text  : Unbounded_String;
      Count : Natural := 0;
      Prefix : constant String := "rm_pressure_";
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Header);
      while not Ada.Text_IO.End_Of_File (File) loop
         Append (Text, Ada.Text_IO.Get_Line (File) & ASCII.LF);
      end loop;
      Ada.Text_IO.Close (File);
      declare
         S : constant String := To_String (Text);
      begin
         for P of Ported loop
            Assert (Ada.Strings.Fixed.Index (S, Prefix & P.all & "(") > 0,
                    P.all & " is not in the C header");
         end loop;
         --  Count the function names of the header.
         declare
            Pos : Natural := S'First;
            Hit : Natural;
         begin
            loop
               Hit := Ada.Strings.Fixed.Index (S, Prefix, Pos);
               exit when Hit = 0;
               Pos := Hit + Prefix'Length;
               if Ada.Strings.Fixed.Index
                    (S (Pos .. Natural'Min (S'Last, Pos + 80)), "(") > 0
               then
                  Count := Count + 1;
               end if;
            end loop;
         end;
      end;
      Assert (Count > 0, "no function name found in the C header");
   end Test_Coverage;

   overriding procedure Register_Tests (T : in out Case_Type) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Replay'Access, "replay thickness.tsv");
      Register_Routine (T, Test_Invalid'Access, "invalid input");
      Register_Routine (T, Test_Coverage'Access, "header coverage");
   end Register_Tests;

   overriding function Name (T : Case_Type) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("thickness");
   end Name;

end Thickness_Tests;
