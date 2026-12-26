package body Ricemath_Pressure is
   function Reason (S : Status) return String is
   begin
      case S is
         when Ok =>
            return "no error";
         when Out_Of_Range =>
            return "argument is outside its range";
         when Not_Finite =>
            return "the result is not a finite number";
         when Bad_Setting =>
            return "a setting is not valid";
      end case;
   end Reason;
end Ricemath_Pressure;
