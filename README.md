# X-Ray Lab VR, DP-2 Factory and Sandbox VR (Windows)

Two radiation lab games and a fighting sandbox for a Windows PC, played on a Quest headset through Quest Link.

## Install

1. On the PC, install the **Meta Quest Link** app and connect the headset by cable or Air Link.
2. On this page open **Releases** (right-hand side) and download the zips you want: `XRayLabVR-Windows.zip`, `DP2Factory-Windows.zip`, `SandboxVR-Windows.zip`.
3. Right-click each zip, choose **Extract All**, and open the new folder. Don't run the game from inside the zip.
4. In the headset, start Quest Link so you are in the Link home.
5. On the PC, double-click **Play in VR (Quest Link).bat**.

**"Windows protected your PC"**: click **More info**, then **Run anyway**. It appears because the games aren't signed.

**The first start is slow.** X-Ray Lab needs about half a minute to load, and longer on a slower PC.

**It opens on the PC but not in the headset:** close the game. In the Meta Quest Link app go to Settings > General and set Meta Quest Link as the active OpenXR runtime. Go back to the Link home in the headset and start the game again.

**"Talking doesn't work on this PC":** install Microsoft's free Visual C++ runtime from https://aka.ms/vs/17/release/vc_redist.x64.exe and start the game again. Everything else works without it.

**No headset:** use **Play without headset.bat**.

How to play the two labs: see [GUIDE.md](GUIDE.md). The guide for each game is in its zip.

**Sandbox VR contains strong violence and blood and is for adults.** It is single player for now. The labs can show blood too, but only if the host switches FIGHTING on.

## 3D print: the Zak 2000

The Zak 2000 meter from the games as a printable case for an FNIRSI GC-02 board and an SBM-20 tube, with its sounds: [zak-2000-3d-print](zak-2000-3d-print). Read [README.txt](zak-2000-3d-print/README.txt) first. It has not been tested with a real board yet, and the board makes about 430 V, so read the safety part.

## The ZAK-2000 game files

The same meter as it is in the games: its 3D models (they open in Blender), its code and its click: [zak-2000-game-files](zak-2000-game-files).
