with Cylinder_Tests;
with Coverage_Tests;

package body Test_Suite is

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite := new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (new Cylinder_Tests.Test_Case);
      Result.Add_Test (new Coverage_Tests.Test_Case);
      return Result;
   end Suite;

end Test_Suite;
