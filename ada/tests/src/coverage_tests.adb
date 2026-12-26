with Ada.Containers.Indefinite_Ordered_Sets;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with AUnit.Assertions;
with Ricemath_Pressure;

package body Coverage_Tests is

   use AUnit.Assertions;

   package Name_Sets is new Ada.Containers.Indefinite_Ordered_Sets (String);

   Header : constant String := "../capi/include/ricemath_pressure.h";
   Prefix : constant String := "rm_pressure_";

   function Is_Name_Char (C : Character) return Boolean is
     (C in 'a' .. 'z' or else C in '0' .. '9' or else C = '_');

   --  Remove one suffix from the end of Name.
   function Strip (Name, Suffix : String) return String is
     (if Name'Length > Suffix'Length
        and then Name (Name'Last - Suffix'Length + 1 .. Name'Last) = Suffix
      then Name (Name'First .. Name'Last - Suffix'Length) else Name);

   --  The base names of the functions of the C header, read from the header. The _u,
   --  _propagate and _batch forms and the settings functions are not base names.
   function Header_Names return Name_Sets.Set is
      File   : Ada.Text_IO.File_Type;
      Result : Name_Sets.Set;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Header);
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line : constant String := Ada.Text_IO.Get_Line (File);
            From : Natural := Line'First;
            P    : Natural;
         begin
            loop
               P := Ada.Strings.Fixed.Index (Line (From .. Line'Last), Prefix);
               exit when P = 0;
               declare
                  Last : Natural := P + Prefix'Length;
               begin
                  while Last <= Line'Last and then Is_Name_Char (Line (Last)) loop
                     Last := Last + 1;
                  end loop;
                  if Last <= Line'Last and then Line (Last) = '(' then
                     declare
                        N : String := Line (P + Prefix'Length .. Last - 1);
                     begin
                        if N'Length < 9 or else N (N'First .. N'First + 8) /= "settings_" then
                           for Suffix of [String'("_propagate"), "_batch", "_u"] loop
                              declare
                                 S : constant String := Strip (N, Suffix);
                              begin
                                 if S'Length /= N'Length then
                                    N := S;
                                    exit;
                                 end if;
                              end;
                           end loop;
                           Result.Include (N);
                        end if;
                     end;
                  end if;
                  From := Last;
               end;
               exit when From > Line'Last;
            end loop;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      return Result;
   end Header_Names;

   --  The test fails when no name is found or when the port has a name that the header lacks.
   --  It fails for a missing function when RICEMATH_ADA_STRICT=1 (the port is not complete yet).
   procedure Test_Coverage (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Names   : constant Name_Sets.Set := Header_Names;
      Have    : Name_Sets.Set;
      Missing : Natural := 0;
   begin
      Assert (not Names.Is_Empty, "no function found in the C header");
      for N of Ricemath_Pressure.Implemented loop
         Assert (Names.Contains (N.all), N.all & " is not in the C header");
         Have.Include (N.all);
      end loop;
      for N of Names loop
         if not Have.Contains (N) then
            Missing := Missing + 1;
         end if;
      end loop;
      Ada.Text_IO.Put_Line
        (Natural'Image (Natural (Have.Length)) & " of" & Natural'Image (Natural (Names.Length))
         & " functions ported;" & Natural'Image (Missing) & " open");
      if Missing > 0 and then Ada.Environment_Variables.Exists ("RICEMATH_ADA_STRICT")
        and then Ada.Environment_Variables.Value ("RICEMATH_ADA_STRICT") = "1"
      then
         Assert (False, "functions not ported:" & Natural'Image (Missing));
      end if;
   end Test_Coverage;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Coverage'Access, "coverage of the C header");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("coverage");
   end Name;

end Coverage_Tests;
