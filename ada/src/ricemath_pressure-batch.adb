with Ricemath_Pressure.Piping;
with Ricemath_Pressure.Thickness;

package body Ricemath_Pressure.Batch is

   procedure Cylinder_Thickness_Hoop_Batch
     (P, R, S, E : Real_Array; Output : in out Real_Array; Result : out Batch_Result) is
   begin
      if P'Length /= Output'Length
        or else R'Length /= Output'Length
        or else S'Length /= Output'Length
        or else E'Length /= Output'Length
      then
         Result := (Status => Failure (Out_Of_Range, "length", "batch lengths differ"), Bad_Index => 0);
         return;
      end if;
      for Offset in 0 .. Output'Length - 1 loop
         declare
            Value : constant Real_Result := Thickness.Cylinder_Thickness_Hoop
              (P (P'First + Offset), R (R'First + Offset), S (S'First + Offset), E (E'First + Offset));
         begin
            if Value.Status.Status /= Ok then
               Result := (Status => Value.Status, Bad_Index => Offset);
               return;
            end if;
            Output (Output'First + Offset) := Value.Value;
         end;
      end loop;
      Result := (Status => Success, Bad_Index => 0);
   end Cylinder_Thickness_Hoop_Batch;

   procedure Cylinder_Pressure_Hoop_Batch
     (T, R, S, E : Real_Array; Output : in out Real_Array; Result : out Batch_Result) is
   begin
      if T'Length /= Output'Length
        or else R'Length /= Output'Length
        or else S'Length /= Output'Length
        or else E'Length /= Output'Length
      then
         Result := (Status => Failure (Out_Of_Range, "length", "batch lengths differ"), Bad_Index => 0);
         return;
      end if;
      for Offset in 0 .. Output'Length - 1 loop
         declare
            Value : constant Real_Result := Thickness.Cylinder_Pressure_Hoop
              (T (T'First + Offset), R (R'First + Offset), S (S'First + Offset), E (E'First + Offset));
         begin
            if Value.Status.Status /= Ok then
               Result := (Status => Value.Status, Bad_Index => Offset);
               return;
            end if;
            Output (Output'First + Offset) := Value.Value;
         end;
      end loop;
      Result := (Status => Success, Bad_Index => 0);
   end Cylinder_Pressure_Hoop_Batch;

   procedure Pipe_Pressure_Thickness_Batch
     (P, D_O, S : Real_Array; Output : in out Real_Array; Result : out Batch_Result) is
   begin
      if P'Length /= Output'Length
        or else D_O'Length /= Output'Length
        or else S'Length /= Output'Length
      then
         Result := (Status => Failure (Out_Of_Range, "length", "batch lengths differ"), Bad_Index => 0);
         return;
      end if;
      for Offset in 0 .. Output'Length - 1 loop
         declare
            Value : constant Real_Result := Piping.Pipe_Pressure_Thickness
              (P (P'First + Offset), D_O (D_O'First + Offset), S (S'First + Offset));
         begin
            if Value.Status.Status /= Ok then
               Result := (Status => Value.Status, Bad_Index => Offset);
               return;
            end if;
            Output (Output'First + Offset) := Value.Value;
         end;
      end loop;
      Result := (Status => Success, Bad_Index => 0);
   end Pipe_Pressure_Thickness_Batch;

   procedure Pipe_Pressure_Thickness_Simple_Batch
     (P, D_O, S : Real_Array; Output : in out Real_Array; Result : out Batch_Result) is
   begin
      if P'Length /= Output'Length
        or else D_O'Length /= Output'Length
        or else S'Length /= Output'Length
      then
         Result := (Status => Failure (Out_Of_Range, "length", "batch lengths differ"), Bad_Index => 0);
         return;
      end if;
      for Offset in 0 .. Output'Length - 1 loop
         declare
            Value : constant Real_Result := Piping.Pipe_Pressure_Thickness_Simple
              (P (P'First + Offset), D_O (D_O'First + Offset), S (S'First + Offset));
         begin
            if Value.Status.Status /= Ok then
               Result := (Status => Value.Status, Bad_Index => Offset);
               return;
            end if;
            Output (Output'First + Offset) := Value.Value;
         end;
      end loop;
      Result := (Status => Success, Bad_Index => 0);
   end Pipe_Pressure_Thickness_Simple_Batch;

   procedure Pipe_Bending_Stress_Batch
     (M_In, M_Out, I_In, I_Out, Z : Real_Array; Output : in out Real_Array; Result : out Batch_Result) is
   begin
      if M_In'Length /= Output'Length
        or else M_Out'Length /= Output'Length
        or else I_In'Length /= Output'Length
        or else I_Out'Length /= Output'Length
        or else Z'Length /= Output'Length
      then
         Result := (Status => Failure (Out_Of_Range, "length", "batch lengths differ"), Bad_Index => 0);
         return;
      end if;
      for Offset in 0 .. Output'Length - 1 loop
         declare
            Value : constant Real_Result := Piping.Pipe_Bending_Stress
              (M_In (M_In'First + Offset), M_Out (M_Out'First + Offset), I_In (I_In'First + Offset), I_Out (I_Out'First + Offset), Z (Z'First + Offset));
         begin
            if Value.Status.Status /= Ok then
               Result := (Status => Value.Status, Bad_Index => Offset);
               return;
            end if;
            Output (Output'First + Offset) := Value.Value;
         end;
      end loop;
      Result := (Status => Success, Bad_Index => 0);
   end Pipe_Bending_Stress_Batch;

   procedure Pipe_Displacement_Stress_Batch
     (S_A, S_B, S_T : Real_Array; Output : in out Real_Array; Result : out Batch_Result) is
   begin
      if S_A'Length /= Output'Length
        or else S_B'Length /= Output'Length
        or else S_T'Length /= Output'Length
      then
         Result := (Status => Failure (Out_Of_Range, "length", "batch lengths differ"), Bad_Index => 0);
         return;
      end if;
      for Offset in 0 .. Output'Length - 1 loop
         declare
            Value : constant Real_Result := Piping.Pipe_Displacement_Stress
              (S_A (S_A'First + Offset), S_B (S_B'First + Offset), S_T (S_T'First + Offset));
         begin
            if Value.Status.Status /= Ok then
               Result := (Status => Value.Status, Bad_Index => Offset);
               return;
            end if;
            Output (Output'First + Offset) := Value.Value;
         end;
      end loop;
      Result := (Status => Success, Bad_Index => 0);
   end Pipe_Displacement_Stress_Batch;

   procedure Saddle_Shear_Stress_Batch
     (V, R, T : Real_Array; Output : in out Real_Array; Result : out Batch_Result) is
   begin
      if V'Length /= Output'Length
        or else R'Length /= Output'Length
        or else T'Length /= Output'Length
      then
         Result := (Status => Failure (Out_Of_Range, "length", "batch lengths differ"), Bad_Index => 0);
         return;
      end if;
      for Offset in 0 .. Output'Length - 1 loop
         declare
            Value : constant Real_Result := Piping.Saddle_Shear_Stress
              (V (V'First + Offset), R (R'First + Offset), T (T'First + Offset));
         begin
            if Value.Status.Status /= Ok then
               Result := (Status => Value.Status, Bad_Index => Offset);
               return;
            end if;
            Output (Output'First + Offset) := Value.Value;
         end;
      end loop;
      Result := (Status => Success, Bad_Index => 0);
   end Saddle_Shear_Stress_Batch;

   procedure Saddle_Longitudinal_Stress_Batch
     (M, R, T, K1 : Real_Array; Output : in out Real_Array; Result : out Batch_Result) is
   begin
      if M'Length /= Output'Length
        or else R'Length /= Output'Length
        or else T'Length /= Output'Length
        or else K1'Length /= Output'Length
      then
         Result := (Status => Failure (Out_Of_Range, "length", "batch lengths differ"), Bad_Index => 0);
         return;
      end if;
      for Offset in 0 .. Output'Length - 1 loop
         declare
            Value : constant Real_Result := Piping.Saddle_Longitudinal_Stress
              (M (M'First + Offset), R (R'First + Offset), T (T'First + Offset), K1 (K1'First + Offset));
         begin
            if Value.Status.Status /= Ok then
               Result := (Status => Value.Status, Bad_Index => Offset);
               return;
            end if;
            Output (Output'First + Offset) := Value.Value;
         end;
      end loop;
      Result := (Status => Success, Bad_Index => 0);
   end Saddle_Longitudinal_Stress_Batch;

end Ricemath_Pressure.Batch;
