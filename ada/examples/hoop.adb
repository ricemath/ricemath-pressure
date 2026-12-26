with Ada.Long_Float_Text_IO;
with Ada.Text_IO;
with Ricemath_Pressure;          use Ricemath_Pressure;
with Ricemath_Pressure.Cylinder;

procedure Hoop is
   R : constant Result := Cylinder.Lame_Hoop_Stress (50.0E6, 0.0, 0.05, 0.1, 0.05);
begin
   if R.Status /= Ok then
      Ada.Text_IO.Put_Line ("error: " & Texts.To_String (R.Reason));
      return;
   end if;
   Ada.Text_IO.Put ("hoop stress: ");
   Ada.Long_Float_Text_IO.Put (R.Value, Fore => 1, Aft => 1, Exp => 0);
   Ada.Text_IO.Put_Line (" Pa");
end Hoop;
