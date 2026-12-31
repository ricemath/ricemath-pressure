--  Settings: cited constants that the user can change (spec/settings.md).
--
--  The text rules are the same as in the Rust library. No call raises an exception for a bad
--  input: it gives an outcome, and for a config text the kind, the line and the byte range.
--  An Apply call changes nothing when it gives an error.

with Interfaces;
with Ricemath_Pressure.Settings_Data;

package Ricemath_Pressure.Settings is

   type Settings is record
      Constants : Settings_Data.Constants := Settings_Data.Codata2022;
   end record;

   --  The built-in defaults (the rows of spec/constants.tsv).
   function Defaults return Settings;

   type Config_Kind is
     (No_Error, Unknown_Key, Unknown_Set, Bad_Number, Out_Of_Range, Negative_Std_Dev,
      Bad_Syntax, Too_Deep, Duplicate_Key, Duplicate_Section, Not_Supported);

   --  Line: first line is 1, 0 for a call of Set. Start .. Stop: the byte range (0 based, Stop
   --  is after the last byte) of the key or the value that is wrong.
   type Config_Error is record
      Kind  : Config_Kind := No_Error;
      Line  : Natural := 0;
      Start : Natural := 0;
      Stop  : Natural := 0;
   end record;

   type Apply_Result is record
      Status  : Outcome;
      Error   : Config_Error;
      Applied : Natural := 0;   --  the number of lines that were applied
   end record;

   --  A number by key. "name_sd" reads the standard deviation of "name" (as the Value).
   function Get (Item : Settings; Key : String) return Measured_Result;

   --  Sets a number by key. For "name_sd" the Value of the argument becomes the standard deviation.
   procedure Set (Item : in out Settings; Key : String; Value : Measured; Result : out Apply_Result);

   --  Exact integer ratio, with the limits of spec/exact.md (magnitude at most 2**53).
   procedure Set_Fraction
     (Item : in out Settings; Key : String; Num, Den : Long_Long_Integer; Result : out Apply_Result);

   --  FNV-1a, 64 bits, of Yaml (Item); an identifier for settings, not a security hash.
   function Fingerprint (Item : Settings) return Interfaces.Unsigned_64;

   --  Selects a named set for a set field (for example "constants" and "codata2022").
   procedure Set_Named (Item : in out Settings; Key, Set_Key : String; Result : out Apply_Result);

   --  Each value is finite and in its range.
   function Validate (Item : Settings) return Outcome;

   procedure Apply_Yaml (Item : in out Settings; Text : String; Result : out Apply_Result);
   procedure Apply_Env_Text (Item : in out Settings; Text : String; Result : out Apply_Result);

   --  One environment variable; Used is False when the name is not for this library.
   procedure Apply_Env_Var
     (Item : in out Settings; Name, Value : String; Used : out Boolean; Result : out Apply_Result);

   --  The defaults, then the text.
   procedure From_Yaml (Text : String; Item : out Settings; Result : out Apply_Result);

   --  The defaults, then the file. A file that cannot be read gives Bad_Setting.
   procedure From_File (Path : String; Item : out Settings; Result : out Apply_Result);

   --  Applies the variables RICEMATH_PRESSURE_* of the process environment.
   procedure Apply_Environment (Item : in out Settings; Result : out Apply_Result);

   --  The full settings as config text (spec/settings.md section 3.3).
   function Yaml (Item : Settings) return String;

   --  A text that describes each setting: key, unit, citation, text and the value now.
   function Describe (Item : Settings) return String;

   --  The default that the program sets (the order of sources: defaults, file, environment,
   --  values that the program sets). Both calls are safe for tasks.
   procedure Set_Default (Item : Settings);
   function Default return Settings;

   function Image (Kind : Config_Kind) return String;

end Ricemath_Pressure.Settings;
