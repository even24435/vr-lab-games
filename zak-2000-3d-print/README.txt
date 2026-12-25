ZAK-2000: a real case for the FNIRSI GC-02 board and an SBM-20 tube
Outside 52 x 115 mm like the one in the game, 21 mm thick (game: 14). The SBM-20 tube alone is 11 mm and lies behind the board and
screen, so it can't get much thinner with this tube.

NOT YET TESTED WITH A REAL BOARD, and this version (2) has only been test-sliced, not printed yet.

PRINT (Bambu Lab A1, 0.4 mm nozzle, PLA). Speed: NORMAL, not Sport or Ludicrous.
  PRINT_THIS_case                 front, back and buttons, about 6 hours. All settings are already in the file.
  PRINT_THIS_black_screen_frame   black, a few minutes
  optional_click_test             a small slice of both halves (about 1 hour) to try the click first
  SUPPORTS OFF. Both halves stand up. Nothing inside needs supports, so there is nothing to pull out.
  The thin triangle braces on the open side are part of the model: when the print is cold, bend them gently until they snap off.
  They only touch the edge that is hidden inside the joint. Take the thin brim off the bottom end.
  If you use the .stl files instead: supports off, 5 mm brim, 0.12 mm layers, 4 walls.

CHECK WITH THE REAL BOARD
  The board sizes come from photos of two GC-02 boards. How high the screen and buttons stand is an estimate. Stand
  0_TEST_height_gauge next to them: the case expects screen 2.6 and buttons 2.5 mm above the board.
BATTERY   the GC-02's own one (label 602648, 6 x 26 x 48 mm) clicks under two springy rails. Don't use a thicker one, don't force it.
CLOSING   press the halves together until both sides click, then put in the two M3 screws. The screws are what holds it for good.

ALSO NEEDED two M3 x 10 screws, the two bottom screws out of the GC-02, thin foam tape, Kapton tape, clip-on holders for the tube
  ends. Optional: a clear 34 x 37 mm plastic sheet for the screen, two 3 mm LEDs for the two holes at the top (the GC-02 has no
  output for those two, so without wiring they are only for looks).

THE SCREEN The Zak's screen is 34.1 x 37.4 mm. The GC-02's lit part is smaller (about 28 x 28), so nothing has to be covered: the
  black frame fills the rest and the whole thing looks Zak-sized.

BUTTONS    left = down, right = up, big middle = OK/power, small left = back, small right = settings.
USB-C and the pin hole for the small side button are on the left side.

SAFETY, please read
  The board makes about 430 V for the tube. It gives a nasty shock and stays charged for a while after switching off.
  1. Do the opening, soldering and tube swap together with an adult who knows electronics.
  2. Switch off, unplug USB, unplug the battery, and wait a few minutes before touching the board or the tube.
  3. Never power it with the case open. Never bend, pierce or squeeze the silver battery; the rails only stop it falling out, they must not press on it.
  4. Never solder on the SBM-20 itself, use clips. + goes to the + end (marked on the tube), - to the metal body end.
     Wrong way round puts the high voltage on the metal body behind the grille.
  5. Cover both tube ends and the wires with heat-shrink, and stick Kapton tape over the inside of the grille and over the
     board under the tube, before closing it.

THE READING The GC-02 is set up for its own small tube. An SBM-20 counts differently, so clicks are real but the uSv/h number will be
  WRONG. Don't use it to judge if something is safe.

SOUNDS     in the folder "sounds": every Zak sound on its own (.wav) and one full demo (.wav and .mp3). The GC-02 only has a buzzer,
  so it can't play these by itself.

ZAK-2000_real.step is the CAD file you can edit in Fusion, FreeCAD or Onshape.
