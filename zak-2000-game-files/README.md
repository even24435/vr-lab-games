# ZAK-2000: the game files

The ZAK-2000 meter as it is in the VR games (X-Ray Lab VR and DP-2 Factory), with its five plug-in probes.
Want to print a real one? That is in [zak-2000-3d-print](../zak-2000-3d-print).

![ZAK-2000 and its probes](picture.png)

## 3d-models
`.glb` files at real size. They open in Blender (File > Import > glTF 2.0), in the Windows 3D viewer and in most game engines.

| File | What it is |
|---|---|
| `zak2000.glb` | the meter, with the parts inside |
| `probe_pancake.glb` | pancake probe |
| `probe_beta-1-1.glb` | Beta-1-1 probe |
| `probe_sbt-10.glb` | SBT-10 probe |
| `probe_hr.glb` | high-range probe |
| `probe_nai.glb` | NaI gamma probe |

The screen is blank in these files: the game draws the numbers on it while you play.

## code
The Godot 4.7 scripts: `zach2000.gd` (how it counts, clicks and overloads), `zach2000_face.gd` (the screen),
`zach2000_probes.gd` (the probes), `models/` (builds the 3D model), `sounds/`. The game calls it the Zach 2000.

**These scripts are parts of a bigger game and do not run on their own.** They show how the meter works, or can be a start
for your own game. To play with it, download the games from the [releases](../../../releases).

`click.wav` is the click sound the meter starts from (the game plays it a little higher).

It is a game meter: the readings are made up for the game and are not for measuring real radiation.
