package body Ricemath_Pressure.Forms is

   function Plain (Eval : Evaluator; Values : Real_Array) return Real_Result is
      Ev : constant Evaluation := Eval (Values);
   begin
      if Ev.Status.Status /= Ok then
         return (Status => Ev.Status, Value => 0.0);
      end if;
      return (Status => Success, Value => Ev.V (1));
   end Plain;

   function Propagate_Single
     (Eval : Evaluator; Input_Names : Name_Array; Ranges : Range_Array;
      Values, Std_Devs : Real_Array; Correlation : Matrix) return Propagated_Result
   is
      Set    : constant Propagated_Set :=
        Propagate (Input_Names, Ranges, Values, Std_Devs, Correlation, Eval);
      Result : Propagated_Result;
   begin
      Result.Status := Set.Status;
      if Set.Status.Status /= Ok then
         return Result;
      end if;
      if not Set.Outputs (1).Available then
         Result.Status := Failure (Unavailable, Reason => Names.To_String (Set.Outputs (1).Reason));
         return Result;
      end if;
      Result.Output := Set.Outputs (1).Item;
      Result.Count := Values'Length;
      for I in 1 .. Values'Length loop
         Result.Gradient (I) := Set.Gradient (1, I);
      end loop;
      return Result;
   end Propagate_Single;

   function To_U (P : Propagated_Result) return Uncertain_Result is
     ((Status => P.Status, Item => P.Output));

   function Failed (Status : Outcome; N, M : Natural) return Evaluation is
      Result : Evaluation;
   begin
      Result.Status := Status;
      Result.N := N;
      Result.M := M;
      return Result;
   end Failed;

   function One_Output
     (Value : Real; Gradient : Real_Array; Argument : String) return Evaluation
   is
      E : Evaluation;
   begin
      E.N := Gradient'Length;
      E.M := 1;
      E.V (1) := Value;
      for I in 1 .. Gradient'Length loop
         E.G (1, I) := Gradient (Gradient'First + I - 1);
      end loop;
      return Finite_Or_Error (E, Argument);
   end One_Output;

end Ricemath_Pressure.Forms;
