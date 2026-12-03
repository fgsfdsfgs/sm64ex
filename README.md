<p align="center"><img src="https://raw.githubusercontent.com/JhondyDario/Greeny/main/docs/img/ports.png" alt="" width="96"></p>

# Super Mario 64 with Greeny achievements

The Nintendo Switch port of sm64ex with **46 [Greeny](https://github.com/JhondyDario/Greeny) achievements**: live
pop-ups while you play, your Greeny profile and the Tesla overlay. It is the first port that uses the open-source
[Greeny SDK](https://github.com/JhondyDario/Greeny/tree/main/sdk).

<p align="center"><img src="https://raw.githubusercontent.com/JhondyDario/Greeny/main/docs/img/sm64_port_achievement.gif" alt="An achievement unlocking in Super Mario 64" width="70%"></p>

## Get it

- **Windows, one click:** download **Greeny-SM64-Builder.zip** from the [releases](https://github.com/JhondyDario/greeny-sm64/releases/latest),
  open `Build port.bat` and pick **your own** Super Mario 64 ROM (USA). You need Docker Desktop.
- **By hand:** put `baserom.us.z64` in this folder and run
  `docker run --rm -v "${PWD}:/src" -w /src devkitpro/devkita64:latest make TARGET_SWITCH=1 -j4`.

Copy the `.nro` to `sdmc:/switch/sm64/sm64.nro` (its own folder, no spaces or parentheses in the name: some HOME menu
forwarders cut the path at the first space) and open it as an application (hold R while starting a game, or as a
forwarder). You need [Greeny](https://github.com/JhondyDario/Greeny/releases/latest) 1.0.2 or newer.
No game files are included here.

## What Greeny changed

Only `src/pc/greeny.h` (the SDK), `src/pc/greeny_sm64.c` (reads the save and Mario's state), three calls in
`src/pc/pc_main.c` and a small `Makefile` fix for current devkitPro images. Want achievements in your own port?
See the [Greeny SDK](https://github.com/JhondyDario/Greeny/tree/main/sdk).

---

# sm64ex
Nintendo Switch port of [sm64ex](https://github.com/sm64pc/sm64ex). 

Feel free to report bugs and contribute, but remember, there must be **no upload of any copyrighted asset**. 
Run `./extract_assets.py --clean && make clean` or `make distclean` to remove ROM-originated content.

## New features (of sm64ex)

 * Options menu with various settings, including button remapping.
 * Optional external data loading (so far only textures and assembled soundbanks), providing support for custom texture packs.
 * Optional analog camera and mouse look (using [Puppycam](https://github.com/FazanaJ/puppycam)).
 * Optional OpenGL1.3-based renderer for older machines, as well as the original GL2.1, D3D11 and D3D12 renderers from Emill's [n64-fast3d-engine](https://github.com/Emill/n64-fast3d-engine/).
 * Option to disable drawing distances.
 * Optional model and texture fixes (e.g. the smoke texture).
 * Skip introductory Peach & Lakitu cutscenes with the `--skip-intro` CLI option
 * Cheats menu in Options (activate with `--cheats` or by pressing L thrice in the pause menu).
 * Support for both little-endian and big-endian save files (meaning you can use save files from both sm64-port and most emulators), as well as an optional text-based save format.

Recent changes in Nightly have moved the save and configuration file path to `%HOMEPATH%\AppData\Roaming\sm64ex` on Windows and `$HOME/.local/share/sm64ex` on Linux. This behaviour can be changed with the `--savepath` CLI option.
For example `--savepath .` will read saves from the current directory (which not always matches the exe directory, but most of the time it does);
   `--savepath '!'` will read saves from the executable directory.

## Building
For building instructions, please refer to the [wiki](https://github.com/sm64pc/sm64ex/wiki).

For Nintendo Switch building instructions, please refer to [this page](https://github.com/fgsfdsfgs/sm64ex/wiki/Compiling-for-Nintendo-Switch).

**Make sure you have MXE first before attempting to compile for Windows on Linux and WSL. Follow the guide on the wiki.**
