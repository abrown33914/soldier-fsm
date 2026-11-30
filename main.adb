with Ada.Text_IO;         use Ada.Text_IO;
with Ada.Integer_Text_IO; use Ada.Integer_Text_IO;
with Ada.Strings.Fixed;   use Ada.Strings.Fixed;

procedure Main is

   --  numbers that never change (constants are allowed to be global, R1)
   Max_SHP       : constant Integer := 20;
   Start_SHP     : constant Integer := 10;
   High_SHP      : constant Integer := 14;
   Low_SHP       : constant Integer := 6;
   Breakable_Gap : constant Integer := 3;
   Outgunned_Gap : constant Integer := 3;

   --  R2: the 5 modes as an enumeration type
   type Mode_Type is (Homing, Patrolling, Attacking, Defending, Retreating);

   --  bigger number type so 16807 * seed doesn't overflow a normal Integer
   type Seed_Type is range 0 .. 2**47;

   --  pads event words to 6 characters
   function Pad_Event (Text : String) return String is
   begin
      return Head (Text, 6);
   end Pad_Event;

   --  R3: rolls one die (1-6) and updates the seed through its parameter
   function Roll_D6 (Seed : in out Seed_Type) return Integer is
   begin
      Seed := (16807 * Seed) mod 2147483647;
      return Integer (Seed mod 6) + 1;
   end Roll_D6;

   --  R5: one round of fighting, shared by attacking, defending and retreating
   --  thresholds come in by value (in), SHP / EHP / seed get updated (in out)
   procedure Combat
     (Soldier_Needs : in     Integer;
      Enemy_Needs   : in     Integer;
      SHP           : in out Integer;
      EHP           : in out Integer;
      Seed          : in out Seed_Type;
      Defeated      : in out Integer;
      Event         :    out String)
   is
      Roll   : Integer;
      Damage : Integer;
   begin
      Event := Pad_Event ("-");

      --  soldier attacks
      if Soldier_Needs > 0 then
         Roll := Roll_D6 (Seed);
         if Roll >= Soldier_Needs then
            Damage := Roll_D6 (Seed);
            EHP := EHP - Damage;
            if EHP <= 0 then
               EHP      := 0;
               Defeated := Defeated + 1;
               Event    := Pad_Event ("DEFEAT");
            end if;
         end if;
      end if;

      --  enemy hits back if still alive
      if EHP > 0 and then Enemy_Needs > 0 then
         Roll := Roll_D6 (Seed);
         if Roll >= Enemy_Needs then
            Damage := Roll_D6 (Seed);
            SHP := SHP - Damage;
         end if;
      end if;
   end Combat;

   --  R4: one function per mode, each returns the next mode

   --  HOMING: heal at base, go patrol when full
   function Step_Homing
     (SHP   : in out Integer;
      Seed  : in out Seed_Type;
      Event :    out String) return Mode_Type
   is
      Heal : Integer;
   begin
      Event := Pad_Event ("-");
      Heal  := Roll_D6 (Seed);
      SHP   := SHP + Heal;
      if SHP > Max_SHP then
         SHP := Max_SHP;
      end if;

      if SHP >= Max_SHP then
         return Patrolling;
      else
         return Homing;
      end if;
   end Step_Homing;

   --  PATROLLING: look for an enemy, then attack / defend / retreat
   function Step_Patrolling
     (SHP        : in     Integer;
      EHP        : in out Integer;
      Seed       : in out Seed_Type;
      Encounters : in out Integer;
      Event      :    out String) return Mode_Type
   is
      Check_Roll : Integer;
      D1, D2, D3 : Integer;
   begin
      Event := Pad_Event ("-");

      if EHP = 0 then
         Check_Roll := Roll_D6 (Seed);
         if Check_Roll = 6 then
            D1         := Roll_D6 (Seed);
            D2         := Roll_D6 (Seed);
            D3         := Roll_D6 (Seed);
            EHP        := D1 + D2 + D3;
            Encounters := Encounters + 1;
            Event      := Pad_Event ("SPAWN");
         end if;
      end if;

      if EHP = 0 then
         return Patrolling;
      elsif SHP >= EHP + Breakable_Gap then
         return Attacking;
      elsif SHP <= EHP - Outgunned_Gap then
         return Retreating;
      else
         return Defending;
      end if;
   end Step_Patrolling;

   --  ATTACKING: fight hard
   function Step_Attacking
     (SHP      : in out Integer;
      EHP      : in out Integer;
      Seed     : in out Seed_Type;
      Defeated : in out Integer;
      KIA      : in out Integer;
      Event    :    out String) return Mode_Type
   is
   begin
      Combat (3, 4, SHP, EHP, Seed, Defeated, Event);

      if SHP <= 0 then
         --  soldier died
         KIA   := KIA + 1;
         SHP   := Start_SHP;
         EHP   := 0;
         Event := Pad_Event ("KIA");
         return Homing;
      end if;

      if EHP = 0 then
         return Patrolling;
      elsif SHP < High_SHP then
         return Defending;
      else
         return Attacking;
      end if;
   end Step_Attacking;

   --  DEFENDING: fight carefully, heal 1
   function Step_Defending
     (SHP      : in out Integer;
      EHP      : in out Integer;
      Seed     : in out Seed_Type;
      Defeated : in out Integer;
      KIA      : in out Integer;
      Event    :    out String) return Mode_Type
   is
   begin
      Combat (4, 5, SHP, EHP, Seed, Defeated, Event);

      if SHP <= 0 then
         --  soldier died
         KIA   := KIA + 1;
         SHP   := Start_SHP;
         EHP   := 0;
         Event := Pad_Event ("KIA");
         return Homing;
      end if;

      SHP := SHP + 1;
      if SHP > Max_SHP then
         SHP := Max_SHP;
      end if;

      if EHP = 0 then
         return Patrolling;
      elsif SHP <= Low_SHP then
         return Retreating;
      else
         return Defending;
      end if;
   end Step_Defending;

   --  RETREATING: try to run away, heal 2
   function Step_Retreating
     (SHP      : in out Integer;
      EHP      : in out Integer;
      Seed     : in out Seed_Type;
      Defeated : in out Integer;
      Escaped  : in out Integer;
      KIA      : in out Integer;
      Event    :    out String) return Mode_Type
   is
      Escape_Roll : Integer;
   begin
      Escape_Roll := Roll_D6 (Seed);
      if Escape_Roll >= 5 then
         EHP     := 0;
         Escaped := Escaped + 1;
         Event   := Pad_Event ("ESCAPE");
      else
         Combat (0, 5, SHP, EHP, Seed, Defeated, Event);

         if SHP <= 0 then
            --  soldier died
         KIA   := KIA + 1;
            SHP   := Start_SHP;
            EHP   := 0;
            Event := Pad_Event ("KIA");
            return Homing;
         end if;
      end if;

      SHP := SHP + 2;
      if SHP > Max_SHP then
         SHP := Max_SHP;
      end if;

      if EHP = 0 then
         return Homing;
      elsif SHP > EHP - Outgunned_Gap then
         return Defending;
      else
         return Retreating;
      end if;
   end Step_Retreating;

   --  reads one line, only accepts a whole number (anything else = INVALID INPUT)
   function Read_Strict_Line (Value : out Long_Long_Integer) return Boolean is
      Line : String (1 .. 256);
      Last : Natural;
      Idx  : Natural;
   begin
      if End_Of_File then
         return False;
      end if;

      Get_Line (Line, Last);
      if Last = 0 then
         return False;
      end if;

      while Last > 0 and then (Line (Last) = ' ' or else Line (Last) = Character'Val (13)) loop
         Last := Last - 1;
      end loop;

      Idx := 1;
      while Idx <= Last and then Line (Idx) = ' ' loop
         Idx := Idx + 1;
      end loop;

      if Idx > Last then
         return False;
      end if;

      for I in Idx .. Last loop
         if Line (I) not in '0' .. '9' then
            return False;
         end if;
      end loop;

      Value := Long_Long_Integer'Value (Line (Idx .. Last));
      return True;
   exception
      when others =>
         return False;
   end Read_Strict_Line;

   --  prints one summary row
   procedure Print_Summary_Line (Label : in String; Count : in Integer) is
   begin
      Put (Head (Label, 12));
      Put (Count, Width => 6);
      New_Line;
   end Print_Summary_Line;

   --  R1: main program. All variables live here, declared last,
   --  so no other subprogram can see them (no globals)
   procedure Run is
      Raw_Seed   : Long_Long_Integer;
      Raw_N      : Long_Long_Integer;
      Extra_Line : Long_Long_Integer;

      Seed       : Seed_Type;
      N          : Integer;

      Current    : Mode_Type := Homing;
      Next_Mode  : Mode_Type;
      SHP        : Integer   := Start_SHP;
      EHP        : Integer   := 0;
      Event      : String (1 .. 6);

      Count_Homing     : Integer := 0;
      Count_Patrolling : Integer := 0;
      Count_Attacking  : Integer := 0;
      Count_Defending  : Integer := 0;
      Count_Retreating : Integer := 0;
      Encounters       : Integer := 0;
      Defeated         : Integer := 0;
      Escaped          : Integer := 0;
      KIA              : Integer := 0;
   begin
      if not Read_Strict_Line (Raw_Seed) or else not Read_Strict_Line (Raw_N) then
         Put_Line ("INVALID INPUT");
         return;
      end if;

      if Raw_Seed < 1 or else Raw_Seed > 2147483646 or else
         Raw_N < 1 or else Raw_N > 99999 or else
         Read_Strict_Line (Extra_Line)
      then
         Put_Line ("INVALID INPUT");
         return;
      end if;

      Seed := Seed_Type (Raw_Seed);
      N    := Integer (Raw_N);

      Put_Line (" ITER  MODE        SHP  EHP  EVENT   NEXT");

      for Iter in 1 .. N loop
         --  run the current mode (case has to cover all 5)
         case Current is
            when Homing =>
               Count_Homing := Count_Homing + 1;
               Next_Mode    := Step_Homing (SHP, Seed, Event);
            when Patrolling =>
               Count_Patrolling := Count_Patrolling + 1;
               Next_Mode        := Step_Patrolling (SHP, EHP, Seed, Encounters, Event);
            when Attacking =>
               Count_Attacking := Count_Attacking + 1;
               Next_Mode       := Step_Attacking (SHP, EHP, Seed, Defeated, KIA, Event);
            when Defending =>
               Count_Defending := Count_Defending + 1;
               Next_Mode       := Step_Defending (SHP, EHP, Seed, Defeated, KIA, Event);
            when Retreating =>
               Count_Retreating := Count_Retreating + 1;
               Next_Mode        := Step_Retreating (SHP, EHP, Seed, Defeated, Escaped, KIA, Event);
         end case;

         --  print the row
         Put (Iter, Width => 5);
         Put ("  ");
         Put (Head (Mode_Type'Image (Current), 10));
         Put ("  ");
         Put (SHP, Width => 3);
         Put ("  ");
         Put (EHP, Width => 3);
         Put ("  ");
         Put (Event);
         Put ("  ");
         Put_Line (Mode_Type'Image (Next_Mode));

         Current := Next_Mode;
      end loop;

      New_Line;
      Put_Line ("SUMMARY");
      Print_Summary_Line ("HOMING", Count_Homing);
      Print_Summary_Line ("PATROLLING", Count_Patrolling);
      Print_Summary_Line ("ATTACKING", Count_Attacking);
      Print_Summary_Line ("DEFENDING", Count_Defending);
      Print_Summary_Line ("RETREATING", Count_Retreating);
      Print_Summary_Line ("ENCOUNTERS", Encounters);
      Print_Summary_Line ("DEFEATED", Defeated);
      Print_Summary_Line ("ESCAPED", Escaped);
      Print_Summary_Line ("KIA", KIA);
   end Run;

begin
   Run;
end Main;