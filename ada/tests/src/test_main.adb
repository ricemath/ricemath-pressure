with Ada.Command_Line;
with AUnit.Reporter.Text;
with AUnit.Run;
with Test_Suite;

--  The exit status is 1 when a test fails.
procedure Test_Main is
   function Run is new AUnit.Run.Test_Runner_With_Status (Test_Suite.Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
   Status   : constant AUnit.Status := Run (Reporter);
   use type AUnit.Status;
begin
   if Status /= AUnit.Success then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Test_Main;
