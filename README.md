# Motels & Hotels

**Pay for a room at the front desk, sleep, heal and save.**

A single-player mod for GTA VI on PC.

![A night at a motel](media/1-motel.gif)

![A night at a hotel](media/2-hotel.gif)

![Motel](media/motel.jpg)

![Hotel](media/hotel.jpg)

> **Work in progress.** It is playable, but some things are not solved yet. See [Still to fix](#still-to-fix).

Walk up to the front desk of an open motel or hotel, aim at the receptionist (**L2 / LT**) and take **ONE ROOM**. The camera rises to the sky, time goes by, and you wake up healed with your game saved.

| Kind of place | Price | You wake up with |
|---|---|---|
| Motel | $40 | Full health, nothing more |
| Hotel | $95 | A boost to health, stamina and Focus for 10 minutes |
| Luxury hotel | $240 | The same boost for a full game day (48 minutes) |

## Features

- Choose when to wake up: morning (8:00), afternoon (14:00) or night (21:00), in the game's own list.
- Open places are marked on the map with their name.
- Six places use the game's own reception desks: Starlet Motel, Plaza Island Motel, Rico Huxley Hotels, Tequesta Tides Hotel & Spa, The Sumerian Hotel and Ozius Hotel.
- More places fill the empty parts of the map, with an owner standing outside, such as X Hotel, Congress Inn, Easy Inn Motel and Lagoon.

## Where to find them

| Place | Where |
|---|---|
| Starlet Motel, Easy Inn Motel | Port Gellhorn |
| Plaza Island Motel | Watson Bay |
| Rico Huxley Hotels | Downtown, Vice City |
| Tequesta Tides Hotel & Spa | Tequesta |
| The Sumerian Hotel, Ozius Hotel | North of Vice City |

Look for their names on the map.

## New in 1.1.2

- Sleeping now clears your character's tiredness for real. Before, only part of it was reset.
- The line for the room shows up at the same time as the game's own.

## Requirements

- GTA VI **1.0.2.1**. Other versions are not supported.
- [VISE](https://github.com/letilav0/VISE) **0.9.5 or newer**. Developed with a lightly modified 0.9.5. Everything the mod asks of VISE also exists in 1.3.0, the latest version, but it has not been tested with it in the game.
- Linux with **PengVIn**. For Windows, see below.

## Install

### Linux (PengVIn)

1. Download `motels-and-hotels-1.1.2-pengvin.zip` from the **Releases** page.
2. Extract the `motels_hotels` folder into PengVIn's `mods` folder, usually `~/.local/share/PengVIn/mods`.
3. Turn on VISE and Motels & Hotels in PengVIn, then restart the game.

### Windows

**Experimental: not tested yet.** The mod is made of VISE scripts only, and VISE runs on Windows, so it should work.

1. Download `motels-and-hotels-1.1.2-vise-scripts.zip` from the **Releases** page.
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
