package body UIM.Crisis is

   --  The scenario. Each incident starts at Start, is worst at Peak and is
   --  over at End (ticks, 10 per second). Its severity rises in a straight
   --  line to Peak_Sev and falls in a straight line to zero.
   type Incident is record
      Kind, Region, Lon, Lat : Integer;
      Start, Peak, Finish    : Integer;
      Peak_Sev               : Integer;
      Peak_People            : Integer;   --  people affected at the peak
      Mag                    : Integer;   --  quakes: magnitude x 10
   end record;

   Cycle : constant := 2600;              --  260 s, then it starts again

   Incidents : constant array (1 .. 8) of Incident :=
     --  kind reg  lon  lat  start peak  end  sev   people  mag
     ((1,   1,  -45,  28,    20, 1100, 2300, 75, 1_200_000,  0),  --  storm
      (2,   2,  122,  12,   900,  920, 1700, 90, 2_400_000, 69),  --  quake
      (3,   2,  124,  10,  1100, 1110, 1500, 50,   600_000, 52),  --  aftershock
      (3,   2,  120,  14,  1400, 1410, 1750, 45,   450_000, 48),  --  aftershock
      (4,   3,   15,  40,   150, 1400, 2200, 55,   180_000,  0),  --  wildfire
      (5,   4,   90,  24,   600, 1300, 2100, 60, 3_100_000,  0),  --  flood
      (6,   5,  -98,  38,  1000, 1500, 2300, 70, 5_200_000,  0),  --  grid
      (7,   6,   65,  -5,   700, 1200, 2000, 40,    90_000,  0)); --  shipping

   --  Alert level changes at these totals.
   Elevated_At : constant := 40;
   High_At     : constant := 200;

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

   function Sev (I, T : Integer) return Integer is
      N : Incident renames Incidents (I);
   begin
      if T <= N.Start or else T >= N.Finish then
         return 0;
      elsif T < N.Peak then
         return N.Peak_Sev * (T - N.Start) / (N.Peak - N.Start);
      else
         return N.Peak_Sev * (N.Finish - T) / (N.Finish - N.Peak);
      end if;
   end Sev;

   function Total (T : Integer) return Integer is
      Sum : Integer := 0;
   begin
      for I in Incidents'Range loop
         Sum := Sum + Sev (I, T);
      end loop;
      return Sum;
   end Total;

   function Count_Of_Kind (K, T : Integer) return Integer is
      Sum : Integer := 0;
   begin
      for I in Incidents'Range loop
         if Incidents (I).Kind = K and then Sev (I, T) > 0 then
            Sum := Sum + 1;
         end if;
      end loop;
      return Sum;
   end Count_Of_Kind;

   --  Highest severity among incidents of one kind (0 = none active).
   function Worst_Of_Kind (K, T : Integer) return Integer is
      Best : Integer := 0;
   begin
      for I in Incidents'Range loop
         if Incidents (I).Kind = K then
            Best := Integer'Max (Best, Sev (I, T));
         end if;
      end loop;
      return Best;
   end Worst_Of_Kind;

   function Angle_Of (I : Integer) return Integer is
     ((Incidents (I).Lon + 360) mod 360);

   function Range_Of (I : Integer) return Integer is
     (Clamp (25 + abs Incidents (I).Lat * 7 / 4, 25, 95));

   function Sweep (Tick : Integer) return Integer is
     (Tick * 12 / 5 mod 360);          --  one turn every 15 s

   function Value (Query, A, B : Integer) return Integer is
      I    : constant Integer := Clamp (A, 1, Incidents'Length);
      Tick : constant Integer := Clamp (B, 0, 1_000_000_000);
      T    : constant Integer := Tick mod Cycle;      --  time in the scenario
   begin
      case Query is
         when Incident_Count => return Incidents'Length;
         when Kind           => return Incidents (I).Kind;
         when Region         => return Incidents (I).Region;
         when Longitude      => return Incidents (I).Lon;
         when Latitude       => return Incidents (I).Lat;
         when Severity       => return Sev (I, T);
         when Severity_Level =>
            declare
               S : constant Integer := Sev (I, T);
            begin
               return (if S = 0 then 0 elsif S < 35 then 1
                       elsif S < 65 then 2 else 3);
            end;
         when People         =>
            return Incidents (I).Peak_People / 100 * Sev (I, T)
                   / Incidents (I).Peak_Sev * 100;
         when Trend          =>
            return (if Sev (I, T) = 0 then 0
                    elsif T < Incidents (I).Peak then 1
                    elsif T < Incidents (I).Peak + 60 then 0
                    else -1);
         when Active         => return (if Sev (I, T) > 0 then 1 else 0);
         when Magnitude      => return Incidents (I).Mag;

         when Alert_Level    =>
            declare
               S : constant Integer := Total (T);
            begin
               return (if S >= High_At then 2 elsif S >= Elevated_At then 1
                       else 0);
            end;
         when Total_Index    => return Total (T);
         when Active_Count   =>
            declare
               Sum : Integer := 0;
            begin
               for K in Incidents'Range loop
                  if Sev (K, T) > 0 then
                     Sum := Sum + 1;
                  end if;
               end loop;
               return Sum;
            end;
         when Kind_Count     => return Count_Of_Kind (A, T);
         when People_Total   =>
            declare
               Sum : Integer := 0;
            begin
               for K in Incidents'Range loop
                  Sum := Sum + Incidents (K).Peak_People / 100 * Sev (K, T)
                                / Incidents (K).Peak_Sev * 100;
               end loop;
               return Sum;
            end;
         when Grid_Load      =>
            --  62.0 % normally; the grid incident pushes it towards 83 %.
            return 620 + Worst_Of_Kind (6, T) * 3
                   + Wave (Tick, 90, 14) - 7;
         when Seismic        =>
            declare
               Q : constant Integer :=
                 Worst_Of_Kind (2, T) + Worst_Of_Kind (3, T) * 6 / 10;
            begin
               return Clamp (6 + Q + Wave (Tick, 70, 5) - 2, 0, 100);
            end;
         when Strongest_Mag  =>
            declare
               Best : Integer := 0;
            begin
               for K in Incidents'Range loop
                  if Sev (K, T) > 0 then
                     Best := Integer'Max (Best, Incidents (K).Mag);
                  end if;
               end loop;
               return Best;
            end;
         when Shipping_Delay =>
            return (if Worst_Of_Kind (7, T) = 0 then 0
                    else 4 + Worst_Of_Kind (7, T) * 6 / 10);
         when Wind_Speed     =>
            return (if Worst_Of_Kind (1, T) = 0 then 0
                    else 60 + Worst_Of_Kind (1, T) * 2);

         when Sweep_Angle    => return Sweep (Tick);
         when Blip_Angle     => return Angle_Of (I);
         when Blip_Range     => return Range_Of (I);
         when Blip_Glow      =>
            if Sev (I, T) = 0 then
               return 0;
            else
               --  100 right when the sweep passes, fading over one turn
               return 100 - (Sweep (Tick) - Angle_Of (I) + 360) mod 360
                            * 100 / 360;
            end if;
         when Cycle_Length   => return Cycle;
         when others         => return 0;
      end case;
   end Value;

end UIM.Crisis;
