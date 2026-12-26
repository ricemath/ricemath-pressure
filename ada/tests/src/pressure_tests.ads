with AUnit;
with AUnit.Test_Cases;

--  Tests of the Ada library: replay of the reference data of tests/data (read in place),
--  invalid input, the rules of uncertain numbers, and the coverage test that reads the C header.
--  The tests run from the folder ada/ (ada/gate.sh does this).
package Pressure_Tests is

   type Pressure_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Pressure_Case);
   overriding function Name (T : Pressure_Case) return AUnit.Message_String;

end Pressure_Tests;
