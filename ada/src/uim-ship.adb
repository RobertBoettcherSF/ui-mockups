package body UIM.Ship is

   --  Camera decks. Deck 8 (the hangar) is open to space: no pressure.
   type Deck is record
      Number, Pressure, Oxygen, Gravity, Radiation : Integer;
   end record;

   Decks : constant array (1 .. 6) of Deck :=
     ((8,     0,   0, 100, 2202),     --  hangar deck, vented
      (12, 1013, 209, 100,   14),     --  cargo hold
      (21, 1008, 208,  99,   31),     --  engineering
      (30, 1013, 209, 100,   11),     --  crew quarters
      (41, 1011, 210, 100,    9),     --  medical bay
      (53,  998, 207,  98,   18));    --  observation deck

   --  Grapple run: the lines go out for Out_Ticks, then reel the probe in.
   --  60 s from start to capture keeps it calm (10 ticks a second).
   Out_Ticks  : constant := 120;
   Reel_Ticks : constant := 480;
   Total      : constant := Out_Ticks + Reel_Ticks;
   Hold       : constant := 500;      --  5.00 m: the probe is held

   Start_Distance : constant array (1 .. 6) of Integer :=
     (80399, 79850, 81022, 80614, 79377, 80145);
   Start_RA  : constant array (1 .. 6) of Integer :=      --  00h 36m 56.20 s ...
     (221620, 221588, 221702, 221655, 221541, 221603);
   Start_Dec : constant array (1 .. 6) of Integer :=      --  38 deg 47' 08" ...
     (139628, 139611, 139650, 139602, 139639, 139617);

   --  Reactors: base temperature, flow and load.
   Base_Temp : constant array (1 .. 3) of Integer := (580, 612, 595);
   Base_Flow : constant array (1 .. 3) of Integer := (412, 388, 405);
   Base_Load : constant array (1 .. 3) of Integer := (72, 64, 81);

   function Clamp (X, Low, High : Integer) return Integer is
     (if X < Low then Low elsif X > High then High else X);

   --  Triangle wave: goes 0 up to Height and back down every Period ticks.
   function Wave (Tick, Period, Height : Integer) return Integer is
      P : constant Integer := (if Period < 2 then 2 else Period);
      T : constant Integer := abs Tick mod P;
      Half : constant Integer := P / 2;
   begin
      if T < Half then
         return T * Height / Half;
      else
         return (P - T) * Height / Half;
      end if;
   end Wave;

   --  How much of the reel-in is still to go, 1000 at the start, 0 at capture.
   function Left (Tick : Integer) return Integer is
     (1000 - Clamp (Tick - Out_Ticks, 0, Reel_Ticks) * 1000 / Reel_Ticks);

   function Distance (Unit, Tick : Integer) return Integer is
      L : constant Integer := Left (Tick);
      S : constant Integer := Start_Distance (Unit) - Hold;
   begin
      --  Fast at first, slow near the end: Hold + S * L * L.
      return Hold + S * L / 1000 * L / 1000;
   end Distance;

   function Load_Of_Reactor (R, Tick : Integer) return Integer is
     (Base_Load (R) + Wave (Tick + R * 97, 300 + R * 40, 12) - 4);

   function Value (Query, A, B : Integer) return Integer is
      D : constant Integer := Clamp (A, 1, 6);
      U : constant Integer := Clamp (A, 1, 6);
      R : constant Integer := Clamp (A, 1, 3);
      Tick : constant Integer := Clamp (B, 0, 1_000_000_000);
   begin
      case Query is
         when Deck_Count     => return Decks'Length;
         when Deck_Number    => return Decks (D).Number;
         when Deck_Pressure  => return Decks (D).Pressure;
         when Deck_Oxygen    => return Decks (D).Oxygen;
         when Deck_Gravity   => return Decks (D).Gravity;
         when Deck_Radiation =>
            return Decks (D).Radiation + Wave (Tick, 40, 6) - 3;
         when Deck_Alarm     =>
            return (if Decks (D).Pressure = 0 then 1 else 0);

         when Unit_Distance  => return Distance (U, Tick);
         when Unit_RA        =>
            return Start_RA (U) - (1000 - Left (Tick)) * 3 / 10;
         when Unit_Dec       =>
            return Start_Dec (U) + (1000 - Left (Tick)) / 40;
         when Hook_Load      =>
            declare
               Pull : constant Integer :=
                 (if Tick < Out_Ticks then 0 else 30 + (1000 - Left (Tick)) / 20);
            begin
               if A = 0 then
                  return Pull;
               else
                  return Clamp (Pull + Wave (Tick + U * 13, 50, 6) - 3, 0, 100);
               end if;
            end;
         when Motor_Supply   =>
            return 98 - Clamp (Tick, 0, Total) * 14 / Total;
         when Captured       => return (if Tick >= Total then 1 else 0);
         when Capture_Ticks  => return Total;
         when Extend         => return Clamp (Tick, 0, Out_Ticks) * 1000 / Out_Ticks;

         when Reactor_Count  => return Base_Load'Length;
         when Reactor_Temp   =>
            return Base_Temp (R) + Load_Of_Reactor (R, Tick) - Base_Load (R);
         when Reactor_Flow   =>
            return Base_Flow (R) + Wave (Tick + R * 31, 220, 10) - 5;
         when Reactor_Load   => return Load_Of_Reactor (R, Tick);
         when Total_Output   =>
            return (Load_Of_Reactor (1, Tick) + Load_Of_Reactor (2, Tick)
                    + Load_Of_Reactor (3, Tick)) * 12;
         when Reactor_Warning =>
            return (if Load_Of_Reactor (R, Tick) >= 88 then 1 else 0);
         when Light_Warning  =>
            --  One light at a time warns, moving down the column every 6 s.
            return (if (Tick / 60) mod 14 = A - 1 then 1 else 0);
         when System_Standby =>
            --  Row A is on standby for 20 s out of every 90 s, rows take turns.
            return (if A >= 1 and then (Tick / 900) mod 10 = A - 1
                         and then Tick mod 900 < 200
                    then 1
                    elsif A = 7 then 1      --  auxiliary power: always standby
                    else 0);
         when others         => return 0;
      end case;
   end Value;

end UIM.Ship;
