with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Test_Suites;
with Pressure_Tests;
with Ada.Command_Line;

procedure Test_Runner is

   --  The AUnit way to add a test case is an allocator of an anonymous access type.
   pragma Warnings (Off, "use of an anonymous access type allocator");
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite := new AUnit.Test_Suites.Test_Suite;
   begin
      AUnit.Test_Suites.Add_Test (Result, new Pressure_Tests.Pressure_Case);
      return Result;
   end Suite;
   pragma Warnings (On, "use of an anonymous access type allocator");

   function Run is new AUnit.Run.Test_Runner_With_Status (Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
   use type AUnit.Status;
begin
   if Run (Reporter) /= AUnit.Success then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Test_Runner;
