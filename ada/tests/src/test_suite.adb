with Cylinder_Tests;
with Coverage_Tests;

package body Test_Suite is

   Cylinder_Case : aliased Cylinder_Tests.Test_Case;
   Coverage_Case : aliased Coverage_Tests.Test_Case;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite := new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Cylinder_Case'Access);
      Result.Add_Test (Coverage_Case'Access);
      return Result;
   end Suite;

end Test_Suite;
