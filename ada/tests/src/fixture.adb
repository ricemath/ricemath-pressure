with Ada.Text_IO;
with Ada.Characters.Latin_1;

package body Fixture is

   use Ricemath_Pressure;

   --  Split Line at the character Sep.
   function Field (Line : String; Sep : Character; K : Positive) return String is
      First : Positive := Line'First;
      Count : Positive := 1;
   begin
      for P in Line'Range loop
         if Line (P) = Sep then
            if Count = K then
               return Line (First .. P - 1);
            end if;
            Count := Count + 1;
            First := P + 1;
         end if;
      end loop;
      if Count = K then
         return Line (First .. Line'Last);
      end if;
      return "";
   end Field;

   function Numbers (Text : String) return Vector is
      N : Natural := 0;
   begin
      if Text = "-" or else Text = "" then
         return Vector'(1 .. 0 => 0.0);
      end if;
      for C of Text loop
         if C = ';' then
            N := N + 1;
         end if;
      end loop;
      declare
         V : Vector (1 .. N + 1);
      begin
         for I in V'Range loop
            V (I) := Real'Value (Field (Text, ';', I));
         end loop;
         return V;
      end;
   end Numbers;

   function Read (Path : String; Handler : Row_Handler) return Natural is
      File  : Ada.Text_IO.File_Type;
      Count : Natural := 0;
      First : Boolean := True;
      Tab   : constant Character := Ada.Characters.Latin_1.HT;
   begin
      begin
         Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      exception
         when Ada.Text_IO.Name_Error | Ada.Text_IO.Use_Error =>
            raise Data_Error with "cannot open " & Path;
      end;
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line : constant String := Ada.Text_IO.Get_Line (File);
         begin
            if First then
               First := False;
            elsif Line'Length > 0 then
               Handler
                 (Name     => Field (Line, Tab, 1),
                  Case_Id  => Field (Line, Tab, 2),
                  Output   => Field (Line, Tab, 5),
                  Inputs   => Numbers (Field (Line, Tab, 4)),
                  Value    => Real'Value (Field (Line, Tab, 6)),
                  Gradient => Numbers (Field (Line, Tab, 7)));
               Count := Count + 1;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      return Count;
   end Read;

end Fixture;
