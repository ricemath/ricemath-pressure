--  Array calls over caller-owned memory. Arrays are paired by position, with any bounds.
--  Length errors write nothing. A scalar failure leaves the successful prefix written.
package Ricemath_Pressure.Batch is

   type Batch_Result is record
      Status : Outcome;
      Bad_Index : Natural := 0;  --  zero-based position of a failed element; 0 for length errors
   end record;

   procedure Cylinder_Thickness_Hoop_Batch
     (P, R, S, E : Real_Array; Output : in out Real_Array; Result : out Batch_Result);

   procedure Cylinder_Pressure_Hoop_Batch
     (T, R, S, E : Real_Array; Output : in out Real_Array; Result : out Batch_Result);

   procedure Pipe_Pressure_Thickness_Batch
     (P, D_O, S : Real_Array; Output : in out Real_Array; Result : out Batch_Result);

   procedure Pipe_Pressure_Thickness_Simple_Batch
     (P, D_O, S : Real_Array; Output : in out Real_Array; Result : out Batch_Result);

   procedure Pipe_Bending_Stress_Batch
     (M_In, M_Out, I_In, I_Out, Z : Real_Array; Output : in out Real_Array; Result : out Batch_Result);

   procedure Pipe_Displacement_Stress_Batch
     (S_A, S_B, S_T : Real_Array; Output : in out Real_Array; Result : out Batch_Result);

   procedure Saddle_Shear_Stress_Batch
     (V, R, T : Real_Array; Output : in out Real_Array; Result : out Batch_Result);

   procedure Saddle_Longitudinal_Stress_Batch
     (M, R, T, K1 : Real_Array; Output : in out Real_Array; Result : out Batch_Result);

end Ricemath_Pressure.Batch;
