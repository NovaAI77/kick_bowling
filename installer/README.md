# Building the Kick Strikers installer

1. Install [NSIS](https://nsis.sourceforge.io) (free).
2. In Godot, open **Project > Export**, choose **Windows** and export the game to `installer/build/KickStrikers.exe`.
3. For a new release, change `VER` near the top of `setup.nsi`.
4. Right-click `setup.nsi` and choose **Compile NSIS Script**.

You get `KickStrikers-Setup.exe` in this folder. The game and the installer are ignored by git, so they won't be uploaded.
