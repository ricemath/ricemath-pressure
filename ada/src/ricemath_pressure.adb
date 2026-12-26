package body Ricemath_Pressure is

   procedure Fail (Item : in out Outcome'Class; Status : Status_Kind; Argument : String) is
      Text : constant String :=
        (case Status is
           when Ok              => "",
           when Out_Of_Range    => "argument " & Argument & " is outside its range",
           when Not_Finite      => "the result is not finite for argument " & Argument,
           when Bad_Setting     => "setting " & Argument & " is not valid",
           when Bad_Std_Dev     => "std_dev of input " & Argument & " is negative, infinite or NaN",
           when Bad_Correlation => "correlation matrix " & Argument,
           when Unavailable     => "unavailable: " & Argument);
   begin
      Item.Status := Status;
      Item.Argument := Texts.To_Bounded_String (Argument, Ada.Strings.Right);
      Item.Reason := Texts.To_Bounded_String (Text, Ada.Strings.Right);
   end Fail;

   function Image (Status : Status_Kind) return String is
     (case Status is
        when Ok              => "ok",
        when Out_Of_Range    => "out of range",
        when Not_Finite      => "not finite",
        when Bad_Setting     => "bad setting",
        when Bad_Std_Dev     => "bad std dev",
        when Bad_Correlation => "bad correlation",
        when Unavailable     => "unavailable");

   Lame_Radial : aliased constant String := "lame_radial_stress";
   Lame_Hoop   : aliased constant String := "lame_hoop_stress";
   Sphere      : aliased constant String := "thick_sphere_stresses";

   function Implemented return Name_List is
     [Lame_Radial'Access, Lame_Hoop'Access, Sphere'Access];

end Ricemath_Pressure;
