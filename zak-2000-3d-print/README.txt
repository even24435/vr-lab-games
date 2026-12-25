ZAK-2000: a real case for the FNIRSI GC-02 board and an SBM-20 tube
Outside 52 x 115 mm like the one in the game, but 23 mm thick (game: 14): an 11 mm tube has to fit behind the board.

NOT YET TESTED WITH A REAL BOARD. The sizes come from photos, so print the small fit test first.

PRINT FIRST: A_PRINT_FIRST_fit_test
  The board sizes come from photos of two different GC-02 boards, which agree within 0.3 mm. How high the screen and the buttons
  stand could not be seen in the photos, so check with your own board before printing the big parts.
  - Orange-plate part: put the board in, top edge under the two hooks. The screen must sit in the square hole, each round hole
    must sit over a button, the slit over the three little lamps, and the two bottom screw holes over the posts.
  - Half-ring part: the SBM-20 must drop in without force.
  - Stairs part: stand it next to the screen, then next to a button. Which step (mm) is as high as the screen glass above the
    board, and which is as high as the button top? The case expects screen 2.6 (up to 3.2 is fine) and buttons 2.5.
  If something is off, change SCR_H, SW_H or the positions at the top of zak2000_cadquery.py and export again.

PRINT (Bambu A1 Combo) 0.4 mm nozzle, 0.16-0.2 mm layers, PETG or PLA, 4 walls, 20 % infill, white. All files are already the right way up.
  1_front               open side down, tree supports ON
  2_back                flat side down, supports only for the USB hole and the side edge
  3_buttons             flat, no supports, PETG is best (the arms have to bend)
  4_screen_frame_BLACK  black
  B_CASE_all_parts has 1, 2 and 3 on one plate.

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
  3. Never power it with the case open. Never bend, pierce or squeeze the silver battery; it must lie loose in its tray.
  4. Never solder on the SBM-20 itself, use clips. + goes to the + end (marked on the tube), - to the metal body end.
     Wrong way round puts the high voltage on the metal body behind the grille.
  5. Cover both tube ends and the wires with heat-shrink, and stick Kapton tape over the inside of the grille and over the
     board under the tube, before closing it.

THE READING The GC-02 is set up for its own small tube. An SBM-20 counts differently, so clicks are real but the uSv/h number will be
  WRONG. Don't use it to judge if something is safe.

SOUNDS     in the folder "sounds": every Zak sound on its own (.wav) and one full demo (.wav and .mp3). The GC-02 only has a buzzer,
  so it can't play these by itself.

ZAK-2000_real.step is the CAD file you can edit in Fusion, FreeCAD or Onshape.
