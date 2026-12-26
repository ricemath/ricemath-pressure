package body Ricemath_Pressure is

   function Failure
     (Status : Status_Kind; Argument : String := ""; Reason : String := "")
      return Outcome is
   begin
      return
        (Status   => Status,
         Argument => Names.To_Bounded_String (Argument, Ada.Strings.Right),
         Reason   => Names.To_Bounded_String (Reason, Ada.Strings.Right));
   end Failure;

   function Image (Item : Outcome) return String is
      Arg : constant String := Names.To_String (Item.Argument);
   begin
      case Item.Status is
         when Ok =>
            return "ok";
         when Out_Of_Range =>
            return "argument `" & Arg & "` is outside its range";
         when Not_Finite =>
            return "the result is not finite for argument `" & Arg & "`";
         when Bad_Setting =>
            return "setting `" & Arg & "` is not valid";
         when Bad_Std_Dev =>
            if Arg = "" then
               return "std_dev is negative, infinite or NaN";
            end if;
            return "std_dev of input `" & Arg & "` is negative, infinite or NaN";
         when Bad_Correlation =>
            return "correlation matrix " & Names.To_String (Item.Reason);
         when Unavailable =>
            return "unavailable: " & Names.To_String (Item.Reason);
      end case;
   end Image;

   function Make_Measured (Value, Std_Dev : Real) return Measured_Result is
   begin
      if Is_Finite (Std_Dev) and then Std_Dev >= 0.0 then
         return (Status => Success, Item => (Value => Value, Std_Dev => Std_Dev));
      end if;
      return (Status => Failure (Bad_Std_Dev), Item => (others => <>));
   end Make_Measured;

end Ricemath_Pressure;
