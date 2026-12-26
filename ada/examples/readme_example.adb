--  The example of ada/README.md. ada/gate.sh builds it and compares its output with
--  readme_example.expected.

with Ada.Long_Float_Text_IO;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Ricemath_Pressure;          use Ricemath_Pressure;
with Ricemath_Pressure.Cylinder;

procedure Readme_Example is

   function Text (Item : Real) return String is
      Buffer : String (1 .. 24);
   begin
      Ada.Long_Float_Text_IO.Put (Buffer, Item, Aft => 1, Exp => 0);
      return Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both);
   end Text;

   --  Hoop stress at the bore of a thick cylinder, with plain numbers.
   Stress : constant Real_Result := Cylinder.Lame_Hoop_Stress (50.0e6, 0.0, 0.05, 0.1, 0.05);

   --  The same, with the inner pressure known to 1 MPa (one standard deviation).
   Pressure : constant Measured_Result := Make_Measured (50.0e6, 1.0e6);
   Spread   : constant Uncertain_Result :=
     Cylinder.Lame_Hoop_Stress_U
       (Pressure.Item, Exact (0.0), Exact (0.05), Exact (0.1), Exact (0.05));

   --  A bad input: the outer radius is smaller than the inner radius.
   Bad : constant Real_Result := Cylinder.Lame_Hoop_Stress (50.0e6, 0.0, 0.1, 0.05, 0.07);

begin
   Ada.Text_IO.Put_Line ("hoop stress (Pa): " & Text (Stress.Value));
   Ada.Text_IO.Put_Line ("standard deviation (Pa): " & Text (Spread.Item.Std_Dev));
   if Bad.Status.Status /= Ok then
      Ada.Text_IO.Put_Line ("error: " & Image (Bad.Status));
   end if;
end Readme_Example;
