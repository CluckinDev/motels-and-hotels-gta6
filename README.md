# Motels & Hotels

**Pay for a room at the front desk, sleep, heal and save.**

A single-player mod for GTA VI on PC.

<!-- Screenshots go here -->

> **Work in progress.** It is playable, but some things are not solved yet. See [Still to fix](#still-to-fix).

Walk up to the front desk of an open motel or hotel, aim at the receptionist (**L2 / LT**) and take **ONE ROOM**. The screen fades out, time goes by, and you wake up healed with your game saved.

| Kind of place | Price |
|---|---|
| Motel | $40 |
| Hotel | $95 |
| Luxury hotel | $240 |

## Features

- Choose when to wake up: morning (8:00), afternoon (14:00) or night (21:00), in the game's own list.
- Open places are marked on the map with their name.
- Six places use the game's own reception desks: Starlet Motel, Plaza Island Motel, Rico Huxley Hotels, Tequesta Tides Hotel & Spa, The Sumerian Hotel and Ozius Hotel.
- Five more fill the empty parts of the map, with an owner standing outside.

## Requirements

- GTA VI **1.0.2.1**. Other versions are not supported.
- [VISE](https://github.com/letilav0/VISE). Developed with a lightly modified 0.9.5, and not tested yet with the standard version.
- Linux with **PengVIn**. For Windows, see below.

## Install

### Linux (PengVIn)

1. Download `motels-and-hotels-1.0.14-pengvin.zip` from the **Releases** page.
2. Extract the `motels_hotels` folder into PengVIn's `mods` folder, usually `~/.local/share/PengVIn/mods`.
3. Turn on VISE and Motels & Hotels in PengVIn, then restart the game.

### Windows

**Experimental: not tested yet.** The mod is made of VISE scripts only, and VISE runs on Windows, so it should work.

1. Download `motels-and-hotels-1.0.14-vise-scripts.zip` from the **Releases** page.
2. Extract it into the folder that already holds VISE's `scripts` folder, and let the folders merge.

If you try it, please open an issue to say how it went.

## Settings

Settings are at the top of the scripts. The names and comments in the code are in French.

- `motels_hotels/scripts/motels.luau`: `PRIX` holds the prices.

## Still to fix

- The five added places have not all been checked in the game: an owner may stand in an odd spot.

If you solve one of these, a pull request is very welcome.

## Build from source

`./build.sh` compiles the small native module with any C compiler and puts the archives in `dist/`.

## Make it yours

Fork it, take it apart, fix what bothers you, or use it as the starting point for your own mod. You do not need to ask. The licence only asks that you keep the credits and share your version's source under the same terms.

## Credits

- [GTA VI Landmarks Data](https://gtadb.org) by gtadb.org and contributors (CC BY 4.0), via ViceNet: place positions, trimmed and adapted
- Safehouses mod (GPL-3.0-or-later): positions of some motels
- PengVIn (GPL-3.0): `pengvin_mod.h`, the mod interface
- [VISE](https://github.com/letilav0/VISE) by letilav0 (MIT): the script engine this mod runs on

Vibe-coded with Claude, tested in the game by hand.

## Licence

[GPL-3.0-or-later](LICENSE).

This is an unofficial fan project, not affiliated with Rockstar Games or Take-Two Interactive. It contains no game files.
