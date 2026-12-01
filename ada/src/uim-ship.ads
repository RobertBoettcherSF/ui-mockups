--  Ship screens (v1.14.0): deck-camera, probe-grapple, bridge-reactors.
--  All the numbers those screens show come from here. JavaScript only
--  draws them. Everything is whole numbers in small units, so there is no
--  floating point: kPa in tenths, g in hundredths, distance in centimetres.
--  Time is a Tick counter that the page increases every 100 ms.
package UIM.Ship is

   --  One query number per value. JavaScript: UIM.ship (Query, A, B).
   --  A is the deck, unit, reactor or light (1 = first). B is the Tick.
   Deck_Count       : constant := 1;   --  number of camera decks (6)
   Deck_Number      : constant := 2;   --  deck number shown, e.g. 8 of 53
   Deck_Pressure    : constant := 3;   --  kPa x 10
   Deck_Oxygen      : constant := 4;   --  percent x 10
   Deck_Gravity     : constant := 5;   --  g x 100
   Deck_Radiation   : constant := 6;   --  mR x 100, wobbles a little with B
   Deck_Alarm       : constant := 7;   --  1 when the deck has no pressure

   Unit_Distance    : constant := 10;  --  metres x 100 from unit A to probe
   Unit_RA          : constant := 11;  --  right ascension, seconds x 100
   Unit_Dec         : constant := 12;  --  declination, arcseconds
   Hook_Load        : constant := 13;  --  percent, hook A (0 = average)
   Motor_Supply     : constant := 14;  --  percent
   Captured         : constant := 15;  --  1 when the probe is held
   Capture_Ticks    : constant := 16;  --  ticks from start to capture
   Extend           : constant := 17;  --  how far the lines are out, 0 .. 1000

   Reactor_Count    : constant := 20;  --  3
   Reactor_Temp     : constant := 21;  --  degrees Celsius
   Reactor_Flow     : constant := 22;  --  coolant flow, kg/s
   Reactor_Load     : constant := 23;  --  percent
   Total_Output     : constant := 24;  --  megawatts, all reactors
   Light_Warning    : constant := 25;  --  1 when indicator light A warns
   Reactor_Warning  : constant := 26;  --  1 when reactor A load is high
   System_Standby   : constant := 27;  --  1 when status row A is on standby

   --  Unknown queries give 0.
   function Value (Query, A, B : Integer) return Integer;

end UIM.Ship;
