with Ada.Characters.Handling;
with Ada.Containers.Indefinite_Vectors;
with Ada.Environment_Variables;
with Ada.Long_Float_Text_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Text_IO.Unbounded_IO;

package body Ricemath_Pressure.Settings is

   use Ada.Strings.Unbounded;
   use type Names.Bounded_String;

   Prefix  : constant String := "RICEMATH_PRESSURE_";
   Section : constant String := "pressure";

   protected Default_Store is
      procedure Put (Item : Settings);
      function Get return Settings;
   private
      Value : Settings;
   end Default_Store;

   protected body Default_Store is
      procedure Put (Item : Settings) is
      begin
         Value := Item;
      end Put;

      function Get return Settings is
      begin
         return Value;
      end Get;
   end Default_Store;

   procedure Set_Default (Item : Settings) is
   begin
      Default_Store.Put (Item);
   end Set_Default;

   function Default return Settings is (Default_Store.Get);

   function Defaults return Settings is (Constants => Settings_Data.Codata2022);

   function Image (Kind : Config_Kind) return String is
      Text : String := Config_Kind'Image (Kind);
   begin
      for C of Text loop
         if C = '_' then
            C := ' ';
         end if;
      end loop;
      return Ada.Characters.Handling.To_Lower (Text);
   end Image;

   function Fail (Kind : Config_Kind; Key : String; Line, Start, Stop : Natural) return Apply_Result is
   begin
      return
        (Status  =>
           (Status   => Bad_Setting,
            Argument => Names.To_Bounded_String (Key, Ada.Strings.Right),
            Reason   => Names.To_Bounded_String (Image (Kind), Ada.Strings.Right)),
         Error   => (Kind => Kind, Line => Line, Start => Start, Stop => Stop),
         Applied => 0);
   end Fail;

   ---------------------------------------------------------------------------
   --  Keys

   function Known_Number (Key : String) return Boolean is
   begin
      if Key'Length > 10 and then Key (Key'First .. Key'First + 9) = "constants." then
         for I in 1 .. Settings_Data.Field_Count loop
            if Key (Key'First + 10 .. Key'Last) = Settings_Data.Field_Name (I) then
               return True;
            end if;
         end loop;
      end if;
      return False;
   end Known_Number;

   function Is_Set_Field (Key : String) return Boolean is (Key = "constants");

   function Ends_With_Sd (Key : String) return Boolean is
     (Key'Length > 3 and then Key (Key'Last - 2 .. Key'Last) = "_sd");

   --  The range of every number: finite and above 0.
   function In_Range (V : Real) return Boolean is (Is_Finite (V) and then V > 0.0);

   function Number_Get (Item : Settings; Key : String; Found : out Boolean) return Measured is
   begin
      Found := Known_Number (Key);
      if not Found then
         return Exact (0.0);
      end if;
      return Settings_Data.Get_Field (Item.Constants, Key (Key'First + 10 .. Key'Last), Found);
   end Number_Get;

   procedure Number_Put (Item : in out Settings; Key : String; Value : Measured) is
      Found : Boolean;
   begin
      Settings_Data.Put_Field (Item.Constants, Key (Key'First + 10 .. Key'Last), Value, Found);
   end Number_Put;

   function Get (Item : Settings; Key : String) return Measured_Result is
      Found : Boolean;
      M     : Measured := Number_Get (Item, Key, Found);
   begin
      if Found then
         return (Status => Success, Item => M);
      end if;
      if Ends_With_Sd (Key) then
         M := Number_Get (Item, Key (Key'First .. Key'Last - 3), Found);
         if Found then
            return (Status => Success, Item => Exact (M.Std_Dev));
         end if;
      end if;
      return (Status => Failure (Bad_Setting, Key, "unknown key"), Item => Exact (0.0));
   end Get;

   --  Changes the settings for one key and one value. Kind is No_Error when it worked.
   function Change (Item : in out Settings; Key : String; Value : Measured) return Config_Kind is
      Found : Boolean;
      Old   : Measured;
   begin
      if Known_Number (Key) then
         if not In_Range (Value.Value) then
            return Out_Of_Range;
         end if;
         Number_Put (Item, Key, (Value => Value.Value, Std_Dev => Value.Std_Dev));
         return No_Error;
      end if;
      if Ends_With_Sd (Key) then
         Old := Number_Get (Item, Key (Key'First .. Key'Last - 3), Found);
         if Found then
            if Value.Value /= Value.Value or else Value.Value < 0.0 then
               return Negative_Std_Dev;
            elsif not Is_Finite (Value.Value) then
               return Out_Of_Range;
            end if;
            Number_Put (Item, Key (Key'First .. Key'Last - 3), (Value => Old.Value, Std_Dev => Value.Value));
            return No_Error;
         end if;
      end if;
      return Unknown_Key;
   end Change;

   function To_Result (Kind : Config_Kind; Key : String) return Apply_Result is
   begin
      if Kind = No_Error then
         return (Status => Success, Error => <>, Applied => 1);
      end if;
      return Fail (Kind, Key, 0, 0, 0);
   end To_Result;

   procedure Set (Item : in out Settings; Key : String; Value : Measured; Result : out Apply_Result) is
      Copy : Settings := Item;
      Kind : constant Config_Kind := Change (Copy, Key, Value);
   begin
      Result := To_Result (Kind, Key);
      if Kind = No_Error then
         Item := Copy;
      end if;
   end Set;

   procedure Set_Named (Item : in out Settings; Key, Set_Key : String; Result : out Apply_Result) is
      Found : Boolean;
      C     : Settings_Data.Constants;
   begin
      if not Is_Set_Field (Key) then
         Result := Fail (Unknown_Key, Key, 0, 0, 0);
         return;
      end if;
      C := Settings_Data.By_Key (Set_Key, Found);
      if not Found then
         Result := Fail (Unknown_Set, Key, 0, 0, 0);
         return;
      end if;
      Item.Constants := C;
      Result := (Status => Success, Error => <>, Applied => 1);
   end Set_Named;

   function Validate (Item : Settings) return Outcome is
   begin
      for I in 1 .. Settings_Data.Field_Count loop
         declare
            Name  : constant String := "constants." & Settings_Data.Field_Name (I);
            Found : Boolean;
            M     : constant Measured := Number_Get (Item, Name, Found);
         begin
            if not In_Range (M.Value) then
               return Failure (Bad_Setting, Name, "out of range");
            elsif not Is_Finite (M.Std_Dev) or else M.Std_Dev < 0.0 then
               return Failure (Bad_Std_Dev, Name, "negative or not finite");
            end if;
         end;
      end loop;
      return Success;
   end Validate;

   ---------------------------------------------------------------------------
   --  Numbers: decimal, scientific, or a fraction of two integers

   function Digits_Only (Text : String) return Boolean is
   begin
      if Text'Length = 0 then
         return False;
      end if;
      for C of Text loop
         if C not in '0' .. '9' then
            return False;
         end if;
      end loop;
      return True;
   end Digits_Only;

   --  Rust str::parse::<f64> forms, without inf and nan. Ok is False for a bad text.
   procedure Parse_Decimal (Text : String; Value : out Real; Ok : out Boolean) is
      I        : Positive := Text'First;
      Mantissa : Unbounded_String;
      Seen     : Natural := 0;
      Dot_Seen : Boolean := False;
   begin
      Value := 0.0;
      Ok := False;
      if Text'Length = 0 then
         return;
      end if;
      if Text (I) = '+' or else Text (I) = '-' then
         Append (Mantissa, Text (I));
         I := I + 1;
      end if;
      while I <= Text'Last and then (Text (I) in '0' .. '9' or else (Text (I) = '.' and then not Dot_Seen)) loop
         if Text (I) = '.' then
            Dot_Seen := True;
            if Seen = 0 then
               Append (Mantissa, '0');
            end if;
            Append (Mantissa, '.');
         else
            Seen := Seen + 1;
            Append (Mantissa, Text (I));
         end if;
         I := I + 1;
      end loop;
      if Seen = 0 then
         return;
      end if;
      if Dot_Seen and then Element (Mantissa, Length (Mantissa)) = '.' then
         Append (Mantissa, '0');
      end if;
      if I <= Text'Last then
         if Text (I) /= 'e' and then Text (I) /= 'E' then
            return;
         end if;
         Append (Mantissa, 'E');
         I := I + 1;
         if I <= Text'Last and then (Text (I) = '+' or else Text (I) = '-') then
            Append (Mantissa, Text (I));
            I := I + 1;
         end if;
         if not Digits_Only (Text (I .. Text'Last)) then
            return;
         end if;
         Append (Mantissa, Text (I .. Text'Last));
      end if;
      Value := Real'Value (To_String (Mantissa));
      Ok := Is_Finite (Value);
   exception
      when Constraint_Error =>
         Value := 0.0;
         Ok := False;
   end Parse_Decimal;

   Two_53 : constant := 9_007_199_254_740_992;

   procedure Set_Fraction
     (Item : in out Settings; Key : String; Num, Den : Long_Long_Integer; Result : out Apply_Result)
   is
   begin
      if Num < -Two_53 or else Num > Two_53 or else Den < 1 or else Den > Two_53 then
         Result := Fail (Bad_Number, Key, 0, 0, 0);
         return;
      end if;
      Set (Item, Key, Exact (Real (Num) / Real (Den)), Result);
   end Set_Fraction;

   procedure Parse_Number (Text : String; Value : out Real; Ok : out Boolean) is
      Slash : constant Natural := Ada.Strings.Fixed.Index (Text, "/");
   begin
      if Slash = 0 then
         Parse_Decimal (Text, Value, Ok);
         return;
      end if;
      Value := 0.0;
      Ok := False;
      declare
         Left  : constant String := Text (Text'First .. Slash - 1);
         Right : constant String := Text (Slash + 1 .. Text'Last);
         Neg   : constant Boolean := Left'Length > 0 and then Left (Left'First) = '-';
         Mag   : constant String :=
           (if Left'Length > 0 and then (Left (Left'First) = '-' or else Left (Left'First) = '+')
            then Left (Left'First + 1 .. Left'Last) else Left);
      begin
         if not Digits_Only (Mag) or else not Digits_Only (Right) or else Mag'Length > 18
           or else Right'Length > 18
         then
            return;
         end if;
         declare
            Num : constant Long_Long_Integer := Long_Long_Integer'Value (Mag);
            Den : constant Long_Long_Integer := Long_Long_Integer'Value (Right);
         begin
            if Den = 0 or else Num > Two_53 or else Den > Two_53 then
               return;
            end if;
            Value := Real (Num) / Real (Den);
            if Neg then
               Value := -Value;
            end if;
            Ok := True;
         end;
      end;
   exception
      when Constraint_Error =>
         Value := 0.0;
         Ok := False;
   end Parse_Number;

   ---------------------------------------------------------------------------
   --  The entries that a text gives, applied in this order: sets, values, standard deviations

   type Entry_Kind is (Select_Set, Set_Value, Set_Sd);

   type Config_Entry is record
      Kind  : Entry_Kind;
      Key   : Unbounded_String;
      Text  : Unbounded_String;
      Value : Real := 0.0;
   end record;

   package Entry_Vectors is new Ada.Containers.Indefinite_Vectors (Positive, Config_Entry);

   --  Checks one key and value text and adds an entry. Kind is No_Error when it worked.
   procedure Classify
     (Entries : in out Entry_Vectors.Vector; Key, Text : String; Kind : out Config_Kind;
      On_Key : out Boolean)
   is
      Value : Real;
      Ok    : Boolean;
      Found : Boolean;
   begin
      Kind := No_Error;
      On_Key := False;
      if Is_Set_Field (Key) then
         if Settings_Data.By_Key (Text, Found).Key = Names.Null_Bounded_String then
            null;
         end if;
         if not Found then
            Kind := Unknown_Set;
            return;
         end if;
         Entries.Append (Config_Entry'(Select_Set, To_Unbounded_String (Key), To_Unbounded_String (Text), 0.0));
         return;
      end if;
      declare
         Is_Sd : constant Boolean := Ends_With_Sd (Key) and then Known_Number (Key (Key'First .. Key'Last - 3));
      begin
         if not Known_Number (Key) and then not Is_Sd then
            Kind := Unknown_Key;
            On_Key := True;
            return;
         end if;
         Parse_Number (Text, Value, Ok);
         if not Ok then
            Kind := Bad_Number;
         elsif Is_Sd then
            if Value < 0.0 then
               Kind := Negative_Std_Dev;
            else
               Entries.Append (Config_Entry'(Set_Sd, To_Unbounded_String (Key), To_Unbounded_String (Text), Value));
            end if;
         elsif not In_Range (Value) then
            Kind := Out_Of_Range;
         else
            Entries.Append (Config_Entry'(Set_Value, To_Unbounded_String (Key), To_Unbounded_String (Text), Value));
         end if;
      end;
   end Classify;

   function Apply_Entries
     (Item : in out Settings; Entries : Entry_Vectors.Vector) return Apply_Result
   is
      Copy  : Settings := Item;
      Count : Natural := 0;
      Found : Boolean;
      Dummy : Apply_Result;
   begin
      for Pass in Entry_Kind loop
         for E of Entries loop
            if E.Kind = Pass then
               case Pass is
                  when Select_Set =>
                     Set_Named (Copy, To_String (E.Key), To_String (E.Text), Dummy);
                  when Set_Value =>
                     Number_Put (Copy, To_String (E.Key), Exact (E.Value));
                  when Set_Sd =>
                     declare
                        Base : constant String := To_String (E.Key);
                        Old  : constant Measured := Number_Get (Copy, Base (Base'First .. Base'Last - 3), Found);
                     begin
                        Number_Put (Copy, Base (Base'First .. Base'Last - 3), (Old.Value, E.Value));
                     end;
               end case;
               Count := Count + 1;
            end if;
         end loop;
      end loop;
      Item := Copy;
      return (Status => Success, Error => <>, Applied => Count);
   end Apply_Entries;

   ---------------------------------------------------------------------------
   --  Lines

   type Line_Info is record
      First : Natural;     --  byte offset of the line (0 based)
      Last  : Natural;     --  index in Text of the last byte of the line, without CR
      Start : Positive;    --  index in Text of the first byte
   end record;

   function Trim (Text : String) return String is (Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both));

   --  Removes a comment: a # at the start or after a space, outside quotes.
   function Strip_Comment (Text : String) return String is
      Quote : Character := ASCII.NUL;
   begin
      for I in Text'Range loop
         if Quote /= ASCII.NUL then
            if Text (I) = Quote then
               Quote := ASCII.NUL;
            end if;
         elsif Text (I) = '"' or else Text (I) = ''' then
            Quote := Text (I);
         elsif Text (I) = '#' and then (I = Text'First or else Text (I - 1) = ' ') then
            return Text (Text'First .. I - 1);
         end if;
      end loop;
      return Text;
   end Strip_Comment;

   --  A value: removes one pair of quotes. Ok is False for a quote that does not close.
   function Unquote (Text : String; Ok : out Boolean) return String is
   begin
      Ok := True;
      if Text'Length > 0 and then (Text (Text'First) = '"' or else Text (Text'First) = ''') then
         if Text'Length >= 2 and then Text (Text'Last) = Text (Text'First) then
            return Text (Text'First + 1 .. Text'Last - 1);
         end if;
         Ok := False;
      end if;
      return Text;
   end Unquote;

   procedure Next_Line (Text : String; Position : in out Positive; Line : out Line_Info; More : out Boolean) is
      Stop : Natural := Position;
   begin
      More := Position <= Text'Last;
      Line := (First => Position - Text'First, Last => Position - 1, Start => Position);
      if not More then
         return;
      end if;
      while Stop <= Text'Last and then Text (Stop) /= ASCII.LF loop
         Stop := Stop + 1;
      end loop;
      Line.Last := Stop - 1;
      if Line.Last >= Line.Start and then Text (Line.Last) = ASCII.CR then
         Line.Last := Line.Last - 1;
      end if;
      Position := Stop + 1;
   end Next_Line;

   ---------------------------------------------------------------------------
   --  The .yml form

   --  An empty key of the second level must be followed by a deeper line.
   type Result_Pending is record
      Line  : Natural;
      Start : Natural;
      Stop  : Natural;
   end record;

   pragma Annotate (Gnatcheck, Exempt_On, "Metrics_Cyclomatic_Complexity",
                    "one table-driven reader of all settings keys; a split would hide its form");
   procedure Apply_Yaml (Item : in out Settings; Text : String; Result : out Apply_Result) is
      Entries      : Entry_Vectors.Vector;
      Seen_Keys    : Unbounded_String;      --  keys, each one with a LF after it
      Position     : Positive := Text'First;
      Line_No      : Natural := 0;
      Line         : Line_Info;
      More         : Boolean;
      In_Section   : Boolean := False;
      Section_Seen : Boolean := False;
      Started      : Boolean := False;
      Level1       : Natural := 0;           --  indent of the keys of the section, 0 = not known
      Level2       : Natural := 0;
      Parent       : Unbounded_String;
      Has_Parent   : Boolean := False;
      Pend         : Result_Pending := (others => 0);

      procedure Stop (Kind : Config_Kind; Start, Stop : Natural) is
      begin
         Result := Fail (Kind, "", Line_No, Line.First + Start, Line.First + Stop);
      end Stop;
   begin
      Result := (Status => Success, Error => <>, Applied => 0);
      loop
         Next_Line (Text, Position, Line, More);
         exit when not More;
         Line_No := Line_No + 1;
         declare
            Raw     : constant String := (if Line.Last >= Line.Start then Text (Line.Start .. Line.Last) else "");
            Indent  : Natural := 0;
         begin
            while Indent < Raw'Length and then Raw (Raw'First + Indent) = ' ' loop
               Indent := Indent + 1;
            end loop;
            if Indent < Raw'Length and then Raw (Raw'First + Indent) = ASCII.HT
              and then (not Started or else In_Section or else Indent > 0)
            then
               if Trim (Strip_Comment (Raw)) /= "" or else Indent > 0 then
                  if Indent > 0 or else In_Section then
                     Stop (Bad_Syntax, Indent, Indent + 1);
                     return;
                  end if;
               end if;
            end if;
            declare
               Body_Text : constant String := Trim (Strip_Comment (Raw (Raw'First + Indent .. Raw'Last)));
            begin
               if Body_Text = "" then
                  null;
               elsif Pend.Line > 0 and then (Indent <= Level2 or else Indent = 0) then
                  Result := Fail (Bad_Syntax, "", Pend.Line, Pend.Start, Pend.Stop);
                  return;
               elsif Body_Text = "---" and then not Started then
                  Started := True;
               elsif Indent = 0 then
                  Started := True;
                  if Body_Text (Body_Text'First) = '-' then
                     Stop (Not_Supported, 0, Body_Text'Length);
                     return;
                  end if;
                  declare
                     Colon : constant Natural := Ada.Strings.Fixed.Index (Body_Text, ":");
                  begin
                     if Colon = 0 then
                        Stop (Bad_Syntax, 0, Body_Text'Length);
                        return;
                     end if;
                     if Trim (Body_Text (Body_Text'First .. Colon - 1)) = Section then
                        if Section_Seen then
                           Stop (Duplicate_Section, 0, Colon - 1);
                           return;
                        end if;
                        Section_Seen := True;
                        In_Section := True;
                        declare
                           Rest : constant String := Trim (Body_Text (Colon + 1 .. Body_Text'Last));
                        begin
                           if Rest /= "" then
                              if Rest (Rest'First) in '{' | '[' | '&' | '*' | '!' | '|' | '>' then
                                 Stop (Not_Supported, Colon, Body_Text'Length);
                              else
                                 Stop (Bad_Syntax, Colon, Body_Text'Length);
                              end if;
                              return;
                           end if;
                        end;
                     else
                        In_Section := False;
                     end if;
                  end;
               elsif In_Section then
                  if Body_Text (Body_Text'First) = '-' then
                     Stop (Not_Supported, Indent, Indent + Body_Text'Length);
                     return;
                  end if;
                  declare
                     Colon : Natural := 0;
                  begin
                     for I in Body_Text'Range loop
                        if Body_Text (I) = ':' and then (I = Body_Text'Last or else Body_Text (I + 1) = ' ') then
                           Colon := I;
                           exit;
                        end if;
                     end loop;
                     if Colon = 0 then
                        Stop (Bad_Syntax, Indent, Indent + Body_Text'Length);
                        return;
                     end if;
                     declare
                        Name    : constant String := Trim (Body_Text (Body_Text'First .. Colon - 1));
                        Raw_Val : constant String := Trim (Body_Text (Colon + 1 .. Body_Text'Last));
                        Quoted  : Boolean;
                        Val     : constant String := Unquote (Raw_Val, Quoted);
                        Full    : Unbounded_String;
                        Kind    : Config_Kind;
                        On_Key  : Boolean;
                        Is_Block : constant Boolean := Raw_Val = "";
                        Nested  : Boolean := False;
                     begin
                        if not Quoted or else (Raw_Val /= "" and then Raw_Val (Raw_Val'First) in '{' | '[' | '&' | '*' | '!' | '|' | '>') then
                           Stop (Not_Supported, Indent + Colon, Indent + Body_Text'Length);
                           return;
                        end if;
                        if Level1 = 0 then
                           Level1 := Indent;
                        end if;
                        if Indent = Level1 then
                           Has_Parent := False;
                           Level2 := 0;
                        elsif Indent > Level1 then
                           if not Has_Parent then
                              Stop (Bad_Syntax, Indent, Indent + Name'Length);
                              return;
                           end if;
                           if Level2 = 0 then
                              Level2 := Indent;
                           end if;
                           if Indent > Level2 then
                              Stop (Too_Deep, Indent, Indent + Name'Length);
                              return;
                           elsif Indent < Level2 then
                              Stop (Bad_Syntax, Indent, Indent + Name'Length);
                              return;
                           end if;
                           Nested := True;
                        else
                           Stop (Bad_Syntax, Indent, Indent + Name'Length);
                           return;
                        end if;
                        if Nested then
                           if Name = "set" then
                              Full := Parent;
                           else
                              Full := Parent & "." & Name;
                           end if;
                        else
                           Full := To_Unbounded_String (Name);
                        end if;
                        if Index (Seen_Keys, ASCII.LF & To_String (Full) & (if Nested and then Name = "set" then ":set" else "") & ASCII.LF) > 0
                          or else (not Nested and then not Is_Block and then False)
                        then
                           Stop (Duplicate_Key, Indent, Indent + Name'Length);
                           return;
                        end if;
                        if Is_Block and then not Nested then
                           Parent := To_Unbounded_String (Name);
                           Has_Parent := True;
                           Level2 := 0;
                        elsif Is_Block then
                           Pend := (Line_No, Line.First + Indent, Line.First + Indent + Name'Length);
                        else
                           Append (Seen_Keys, ASCII.LF & To_String (Full) & (if Nested and then Name = "set" then ":set" else "") & ASCII.LF);
                           if not Nested then
                              Has_Parent := False;
                           end if;
                           Classify (Entries, To_String (Full), Val, Kind, On_Key);
                           if Kind /= No_Error then
                              if On_Key then
                                 Stop (Kind, Indent, Indent + Name'Length);
                              else
                                 Stop (Kind, Indent + Colon, Indent + Body_Text'Length);
                              end if;
                              Result.Status.Argument := Names.To_Bounded_String (To_String (Full), Ada.Strings.Right);
                              return;
                           end if;
                        end if;
                     end;
                  end;
               end if;
            end;
         end;
      end loop;
      if Pend.Line > 0 then
         Result := Fail (Bad_Syntax, "", Pend.Line, Pend.Start, Pend.Stop);
         return;
      end if;
      Result := Apply_Entries (Item, Entries);
   end Apply_Yaml;
   pragma Annotate (Gnatcheck, Exempt_Off, "Metrics_Cyclomatic_Complexity");

   ---------------------------------------------------------------------------
   --  The .env form

   --  NAME is RICEMATH_PRESSURE_ + the key in capitals, where "__" stands for ".".
   function Key_Of_Name (Name : String) return String is
      Rest   : constant String := Ada.Characters.Handling.To_Lower (Name (Name'First + Prefix'Length .. Name'Last));
      Result : Unbounded_String;
      I      : Positive := Rest'First;
   begin
      while I <= Rest'Last loop
         if Rest (I) = '_' and then I < Rest'Last and then Rest (I + 1) = '_' then
            Append (Result, '.');
            I := I + 2;
         else
            Append (Result, Rest (I));
            I := I + 1;
         end if;
      end loop;
      return To_String (Result);
   end Key_Of_Name;

   function Has_Prefix (Name : String) return Boolean is
     (Name'Length > Prefix'Length and then Name (Name'First .. Name'First + Prefix'Length - 1) = Prefix);

   procedure Env_Entry
     (Entries : in out Entry_Vectors.Vector; Name, Value : String; Line, Offset : Natural;
      Result : out Apply_Result)
   is
      Quoted : Boolean;
      Val    : constant String := Unquote (Trim (Value), Quoted);
      Key    : constant String := Key_Of_Name (Name);
      Kind   : Config_Kind;
      On_Key : Boolean;
   begin
      Result := (Status => Success, Error => <>, Applied => 0);
      if not Quoted then
         Result := Fail (Bad_Syntax, Key, Line, Offset, Offset + Name'Length + Value'Length + 1);
         return;
      end if;
      Classify (Entries, Key, Val, Kind, On_Key);
      if Kind /= No_Error then
         if On_Key then
            Result := Fail (Kind, Key, Line, Offset, Offset + Name'Length);
         else
            Result := Fail (Kind, Key, Line, Offset + Name'Length + 1, Offset + Name'Length + 1 + Value'Length);
         end if;
      end if;
   end Env_Entry;

   procedure Apply_Env_Text (Item : in out Settings; Text : String; Result : out Apply_Result) is
      Entries  : Entry_Vectors.Vector;
      Position : Positive := Text'First;
      Line_No  : Natural := 0;
      Line     : Line_Info;
      More     : Boolean;
   begin
      Result := (Status => Success, Error => <>, Applied => 0);
      loop
         Next_Line (Text, Position, Line, More);
         exit when not More;
         Line_No := Line_No + 1;
         declare
            Raw  : constant String := (if Line.Last >= Line.Start then Text (Line.Start .. Line.Last) else "");
            Body_Text : constant String := Trim (Raw);
            Skip : Natural := 0;
         begin
            if Body_Text /= "" and then Body_Text (Body_Text'First) /= '#' then
               if Body_Text'Length > 7 and then Body_Text (Body_Text'First .. Body_Text'First + 6) = "export " then
                  Skip := 7;
               end if;
               declare
                  Stripped : constant String := Trim (Body_Text (Body_Text'First + Skip .. Body_Text'Last));
                  Eq       : constant Natural := Ada.Strings.Fixed.Index (Stripped, "=");
               begin
                  if Eq > 0 and then Has_Prefix (Trim (Stripped (Stripped'First .. Eq - 1))) then
                     Env_Entry
                       (Entries, Trim (Stripped (Stripped'First .. Eq - 1)),
                        Stripped (Eq + 1 .. Stripped'Last), Line_No, Line.First, Result);
                     if Result.Status.Status /= Ok then
                        return;
                     end if;
                  end if;
               end;
            end if;
         end;
      end loop;
      Result := Apply_Entries (Item, Entries);
   end Apply_Env_Text;

   procedure Apply_Env_Var
     (Item : in out Settings; Name, Value : String; Used : out Boolean; Result : out Apply_Result)
   is
      Entries : Entry_Vectors.Vector;
   begin
      Used := Has_Prefix (Name);
      Result := (Status => Success, Error => <>, Applied => 0);
      if Used then
         Env_Entry (Entries, Name, Value, 0, 0, Result);
         if Result.Status.Status = Ok then
            Result := Apply_Entries (Item, Entries);
         end if;
      end if;
   end Apply_Env_Var;

   procedure From_Yaml (Text : String; Item : out Settings; Result : out Apply_Result) is
   begin
      Item := Defaults;
      Apply_Yaml (Item, Text, Result);
   end From_Yaml;

   procedure From_File (Path : String; Item : out Settings; Result : out Apply_Result) is
      File : Ada.Text_IO.File_Type;
      Text : Unbounded_String;
   begin
      Item := Defaults;
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (File) loop
         Append (Text, Ada.Text_IO.Unbounded_IO.Get_Line (File));
         Append (Text, ASCII.LF);
      end loop;
      Ada.Text_IO.Close (File);
      Apply_Yaml (Item, To_String (Text), Result);
   exception
      when Ada.Text_IO.Name_Error | Ada.Text_IO.Use_Error | Ada.Text_IO.Status_Error | Ada.Text_IO.Data_Error =>
         Item := Defaults;
         Result := (Status => Failure (Bad_Setting, "path", "the file cannot be read"), Error => <>, Applied => 0);
   end From_File;

   procedure Apply_Environment (Item : in out Settings; Result : out Apply_Result) is
      Text : Unbounded_String;

      procedure Take (Name, Value : String) is
      begin
         if Has_Prefix (Name) then
            Append (Text, Name & "=" & '"' & Value & '"' & ASCII.LF);
         end if;
      end Take;
   begin
      Ada.Environment_Variables.Iterate (Take'Access);
      Apply_Env_Text (Item, To_String (Text), Result);
   end Apply_Environment;

   ---------------------------------------------------------------------------
   --  Written text

   --  The shortest text that gives the same number back.
   function Scientific (V : Real) return String is
      Buffer : String (1 .. 40);
   begin
      for Digits_Count in 1 .. 17 loop
         Ada.Long_Float_Text_IO.Put (Buffer, V, Aft => Digits_Count - 1, Exp => 1);
         if Real'Value (Trim (Buffer)) = V then
            return Trim (Buffer);
         end if;
      end loop;
      Ada.Long_Float_Text_IO.Put (Buffer, V, Aft => 16, Exp => 1);
      return Trim (Buffer);
   end Scientific;

   function Shortest (V : Real) return String is
      Text : constant String := Scientific (V);
      E_Pos : constant Positive := Ada.Strings.Fixed.Index (Text, "E");
      Exponent : constant Integer := Integer'Value (Text (E_Pos + 1 .. Text'Last));
      Digits_Text : Unbounded_String;
      Negative : constant Boolean := Text (Text'First) = '-';
      First : constant Positive := Text'First + (if Negative then 1 else 0);
      Point : constant Integer := 1 + Exponent;
      Result : Unbounded_String;
   begin
      for C of Text (First .. E_Pos - 1) loop
         if C /= '.' then
            Append (Digits_Text, C);
         end if;
      end loop;
      while Length (Digits_Text) > 1 and then Element (Digits_Text, Length (Digits_Text)) = '0' loop
         Delete (Digits_Text, Length (Digits_Text), Length (Digits_Text));
      end loop;
      --  Prefer the smallest denominator when a long decimal is an exact ratio.
      if Length (Digits_Text) > 15 and then Point < Length (Digits_Text)
        and then abs V <= Real (Two_53)
      then
         for Den in 1 .. 100_000 loop
            exit when abs V > Real (Two_53) / Real (Den);
            declare
               Num : constant Long_Long_Integer := Long_Long_Integer (V * Real (Den));
            begin
               if Real (Num) / Real (Den) = V then
                  return Trim (Long_Long_Integer'Image (Num)) & "/" & Trim (Integer'Image (Den));
               end if;
            end;
         end loop;
      end if;
      if Negative then
         Append (Result, '-');
      end if;
      if Point <= 0 then
         Append (Result, "0.");
         for I in 1 .. -Point loop
            Append (Result, '0');
         end loop;
         Append (Result, Digits_Text);
      elsif Point >= Length (Digits_Text) then
         Append (Result, Digits_Text);
         for I in Length (Digits_Text) + 1 .. Point loop
            Append (Result, '0');
         end loop;
      else
         Append (Result, Slice (Digits_Text, 1, Point));
         Append (Result, '.');
         Append (Result, Slice (Digits_Text, Point + 1, Length (Digits_Text)));
      end if;
      return To_String (Result);
   end Shortest;

   function Yaml (Item : Settings) return String is
      Text : Unbounded_String;
      LF   : constant Character := ASCII.LF;
   begin
      Append (Text, Section & ":" & LF);
      Append (Text, "  constants:  # " & Names.To_String (Item.Constants.Key) & LF);
      Append (Text, "    set: " & Names.To_String (Item.Constants.Key) & "  # " & Names.To_String (Item.Constants.Key) & LF);
      for I in 1 .. Settings_Data.Field_Count loop
         declare
            Name  : constant String := Settings_Data.Field_Name (I);
            Found : Boolean;
            pragma Warnings (Off, Found);
            M     : constant Measured := Settings_Data.Get_Field (Item.Constants, Name, Found);
         begin
            Append (Text, "    " & Name & ": " & Shortest (M.Value) & "  # " & Names.To_String (Item.Constants.Key) & LF);
            if M.Std_Dev /= 0.0 then
               Append (Text, "    " & Name & "_sd: " & Shortest (M.Std_Dev) & "  # " & Names.To_String (Item.Constants.Key) & LF);
            end if;
         end;
      end loop;
      return To_String (Text);
   end Yaml;

   function Fingerprint (Item : Settings) return Interfaces.Unsigned_64 is
      use type Interfaces.Unsigned_64;
      Hash : Interfaces.Unsigned_64 := 16#CBF2_9CE4_8422_2325#;
   begin
      for C of Yaml (Item) loop
         Hash := (Hash xor Interfaces.Unsigned_64 (Character'Pos (C))) * 16#0000_0100_0000_01B3#;
      end loop;
      return Hash;
   end Fingerprint;

   function Describe (Item : Settings) return String is
      Text : Unbounded_String;
      LF   : constant Character := ASCII.LF;
   begin
      for I in 1 .. Settings_Data.Info_Count loop
         Append (Text, Settings_Data.Info_Key (I) & ": " & Settings_Data.Info_Text (I) & LF);
         Append (Text, "  source: " & Settings_Data.Info_Citation (I) & LF);
         Append (Text, "  now: " & Names.To_String (Item.Constants.Key) & LF);
      end loop;
      for I in 1 .. Settings_Data.Field_Count loop
         declare
            Name  : constant String := Settings_Data.Field_Name (I);
            Found : Boolean;
            pragma Warnings (Off, Found);
            M     : constant Measured := Settings_Data.Get_Field (Item.Constants, Name, Found);
         begin
            Append (Text, "constants." & Name & " = " & Shortest (M.Value) & " " & Settings_Data.Field_Unit (I));
            Append (Text, (if M.Std_Dev = 0.0 then " (exact)" else " (standard deviation " & Shortest (M.Std_Dev) & ")") & LF);
         end;
      end loop;
      return To_String (Text);
   end Describe;

begin
   Default_Store.Put (Defaults);
end Ricemath_Pressure.Settings;
