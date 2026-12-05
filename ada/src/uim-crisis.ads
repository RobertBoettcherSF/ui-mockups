--  Situation room (v1.15.0): a civil global crisis monitor with an invented
--  example scenario. Storms, earthquakes with aftershocks, wildfires, floods,
--  power-grid and shipping disruptions. Nothing here is real data.
--  All the numbers the screen shows come from here. JavaScript only draws
--  them. Everything is whole numbers: grid load in tenths of a percent,
--  magnitude in tenths, degrees in whole degrees.
--  Time is a Tick counter that the page increases every 100 ms.
--  The scenario runs for Cycle_Ticks (about 4 minutes) and then starts again.
package UIM.Crisis is

   --  One query number per value. JavaScript: UIM.crisis (Query, A, B).
   --  A is the incident (1 = first), B is the Tick.
   Incident_Count : constant := 1;    --  number of incidents (8)
   Kind           : constant := 2;    --  1 storm, 2 quake, 3 aftershock,
                                      --  4 wildfire, 5 flood, 6 power grid,
                                      --  7 shipping
   Region         : constant := 3;    --  1 North Atlantic, 2 Western Pacific,
                                      --  3 Southern Europe, 4 Southern Asia,
                                      --  5 North America, 6 Indian Ocean
   Longitude      : constant := 4;    --  degrees, west is negative
   Latitude       : constant := 5;    --  degrees, south is negative
   Severity       : constant := 6;    --  0 .. 100, 0 = not active
   Severity_Level : constant := 7;    --  0 none, 1 low, 2 moderate, 3 severe
   People         : constant := 8;    --  people affected
   Trend          : constant := 9;    --  -1 falling, 0 steady, 1 rising
   Active         : constant := 10;   --  1 when the incident is active
   Magnitude      : constant := 11;   --  quakes only: magnitude x 10

   Alert_Level    : constant := 20;   --  0 normal, 1 elevated, 2 high
   Total_Index    : constant := 21;   --  sum of all severities
   Active_Count   : constant := 22;   --  incidents active now
   Kind_Count     : constant := 23;   --  A = kind: active incidents of it
   People_Total   : constant := 24;   --  people affected, all incidents
   Grid_Load      : constant := 25;   --  percent x 10
   Seismic        : constant := 26;   --  seismic activity, 0 .. 100
   Strongest_Mag  : constant := 27;   --  strongest active quake, x 10
   Shipping_Delay : constant := 28;   --  hours
   Wind_Speed     : constant := 29;   --  storm wind, km/h (0 = no storm)

   Sweep_Angle    : constant := 30;   --  scan circle, degrees 0 .. 359
   Blip_Angle     : constant := 31;   --  where incident A sits on the circle
   Blip_Range     : constant := 32;   --  percent from the centre
   Blip_Glow      : constant := 33;   --  0 .. 100, bright just after the sweep
   Cycle_Length   : constant := 34;   --  ticks in one scenario run

   --  Unknown queries give 0.
   function Value (Query, A, B : Integer) return Integer;

end UIM.Crisis;
