with Ricemath_Pressure;

--  Reader of the reference data (tests/data/*.tsv). It reads the files in place.
package Fixture is

   type Row_Handler is access procedure
     (Name, Case_Id, Output : String;
      Inputs                : Ricemath_Pressure.Vector;
      Value                 : Ricemath_Pressure.Real;
      Gradient              : Ricemath_Pressure.Vector);

   --  Call Handler for each data row of the file. Gives the number of rows. Raises Data_Error
   --  for a file that cannot be read.
   function Read (Path : String; Handler : Row_Handler) return Natural;

   Data_Error : exception;

end Fixture;
