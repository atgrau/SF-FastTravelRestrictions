# Fast Travel Restrictions

![Fast Travel Restrictions](images/title.png)

**[Website](https://atgrau.github.io/SF-FastTravelRestrictions/)** · **[Nexus Mods](https://www.nexusmods.com/starfield/mods/9155)** · **[Download 3.1.2](https://github.com/atgrau/SF-FastTravelRestrictions/releases/tag/v3.1.2)**

Fast travel has a cost. Skipping the walk, the takeoff or space travel can be charged in credits or health, or blocked. Five modes, from Permissive to Simulation, in Gameplay Options.

**In 5 languages:** English · Español · Français · Deutsch · Italiano

> Every jump through the Settled Systems is logged by your ship's nav beacon. Skipping launch clearance, orbital approach or a proper grav jump costs the Transit Authority extra traffic control, and they bill you for it. Can't pay? It goes on your transit record until you can.

## Shortcuts

Walking, taking off and flying yourself is always free. Only skipping it can be charged or blocked:

- **Skipping the walk**: fast traveling to another point on the planet or station while outside your ship.
- **Skipping takeoff**: leaving the surface without taking off yourself from the pilot seat.
- **Skipping space travel**: reaching another planet without passing through its orbit, or another system without the grav jump animation.

Grav jumps with the animation (seated in the pilot seat, in space) are always free.

## Gameplay Options

Gameplay Options > Fast Travel Restrictions:

| Option | Values | Default |
|---|---|---|
| Fast Travel Mode | Permissive, Streamlined, Realistic, Immersive, Simulation | Streamlined |
| Fast travel cost | Credits, Health | Credits |
| Fast travel on foot | Per mode, Always allowed | Per mode |
| Notifications | Shown, Hidden | Shown |

### Modes

| Mode | Skipping the walk | Skipping takeoff | Skipping space travel | XP bonus |
|---|---|---|---|---|
| Permissive | Free | Free | Free | 0% |
| Streamlined | Free | Charged | Charged | 2% |
| Realistic | Charged | Charged | Charged | 4% |
| Immersive | Blocked | Blocked | Charged | 6% |
| Simulation | Blocked | Blocked | Blocked | 8% |

- **Immersive**: go to your ship and take off yourself.
- **Simulation**: you can only fast travel in space, seated in the pilot seat. To reach other planets, fly in cruise mode; to reach other systems, use the grav jump.

### Fast travel on foot

- **Per mode**: free, charged or blocked, as in the table above.
- **Always allowed**: in Immersive and Simulation, fast travel on foot on a planet is charged instead of blocked, also from inside your landed ship. In stations it is still blocked. The other modes do not change. Reaching orbit with the star map without taking off is still an unauthorized jump.

### Cost

One charge per trip, adding every step you skipped.

| What you skip | Credits | Health |
|---|---|---|
| The walk (fast travel on foot) | 500 credits | 25% affliction chance, no environmental damage |
| The takeoff | 500 credits + mass | 5–10% environmental damage, 25% affliction chance |
| The flight to another planet | 1000 credits + mass | 10–20% environmental damage, 50% affliction chance |
| The flight to another system | 2000 credits + mass | 20–30% environmental damage, 75% affliction chance |
| A blocked step (unauthorized jump) | 10,000 credits + mass | 1–3 afflictions, environmental damage down to 10% health |

- **Mass**: half your ship's mass, as shown in the ship menu, added once per trip.
- **Credits**: what you cannot pay becomes transit debt, collected automatically once you have credits again.
- **Health**: never lethal. Environmental damage heals as usual (sleeping, for one). The mod applies it even when the game's environmental damage option is off.
- **Options**: a trip is charged by the options set when it started.
- **Unauthorized jump**: if the game lets you skip a blocked step, it counts as an unauthorized jump. The optional [Orbit Lock](#orbit-lock-optional-requires-sfse-and-address-library) plugin blocks these jumps instead.

### Notifications

Shows or hides the fee, debt and health notices. When hidden, only the game's own credits notice appears. The environmental damage flash always plays.

## Orbit Lock (optional, requires SFSE and Address Library)

![You must be in orbit of this planet to land](images/orbit_lock_en.png)

In Simulation, the star map can still land the ship directly on a planet it is not orbiting. The mod alone can only charge for it afterwards, as an unauthorized jump. This [SFSE](https://www.nexusmods.com/starfield/mods/106) plugin blocks the landing before it happens and says why, in the mod's 5 languages.

![You must take off with your ship first](images/take_off_first_en.png)

In Immersive and Simulation, it also refuses to leave a planet with the star map while you are on the ground, or in a station.

![You must undock your ship first](images/undock_first_en.png)

It also stops you from setting a course in the star map that the mode does not allow (far travel or grav jump disabled). For another planet in the same system, it tells you to use cruise mode. Without the plugin, the game lets you set the course and refuses when you confirm.

![Use cruise mode to reach this destination](images/cruise_mode_en.png)

- Allowed grav jumps and landing on the planet or moon you are orbiting work as usual.
- Install [SFSE](https://www.nexusmods.com/starfield/mods/106) and [Address Library](https://www.nexusmods.com/starfield/mods/3256).
- Install: copy the `SFSE` folder of [`SF_FastTravelRestrictions_OrbitLock_1.2.zip`](release/3.1.2/SF_FastTravelRestrictions_OrbitLock_1.2.zip) to the game's `Data` folder and start the game through SFSE.
- If it does not recognize the game, it changes nothing and the surcharge applies.
- Log: `Documents\My Games\Starfield\SFSE\Logs\FastTravelRestrictions.log`.

## Help

The game's Help menu has a Fast Travel Restrictions entry with all of the above.

## Languages

English, Spanish, French, German and Italian.

## Installation

Copy both files from `Data` to the game's `Data` folder and enable the plugin:

- `FastTravelRestrictions.esm`
- `FastTravelRestrictions - Main.ba2`

SFSE and Address Library are only needed for the optional Orbit Lock plugin. As with any mod not from Creations, achievements are disabled.

## Stuck in a quest?

If a quest or situation the mod does not foresee needs a trip that it blocks, set Fast Travel Mode to Permissive, make the trip, and switch back to your mode. Then please report it in the Bugs tab on [Nexus Mods](https://www.nexusmods.com/starfield/mods/9155), with the quest and where you were. Please also report it if a quest moves you or your ship and the mod charges you for it.

## Uninstallation

Set Fast Travel Mode to Permissive, save, then remove both files, and `SFSE\Plugins\FastTravelRestrictions.dll` if you installed Orbit Lock.

## Technical overview

The mod is one Papyrus script (`src/FastTravelRestrictions.psc`, about 1,000 lines) on a reference alias for the player, plus a Small Master plugin with the gameplay options, messages and help entry. It needs no script extender; the optional Orbit Lock plugin (`sfse/`) does.

### Trip tracking

- Every star map trip of the player ship is tracked as one trip and charged once, when it ends. A trip is made of `OnShipFarTravel` (same system), `OnShipGravJump` (another system) and `OnShipLanding`.
- These events can arrive in any order, so the logic only relies on which events were seen, never on their order.
- Origin and destination come from the player, not the ship. The origin is a snapshot of the player's position, taken only while stable: same location for two polls in a row, with no trip in progress.
- Fast travel on foot is told apart from trams, elevators, doors and quest moves by requiring the map or scanner menu right before `OnPlayerFastTravel`.

### Charging rules

- **No holes**: every mode that grants an XP bonus has a real charge or block behind each step.
- **When in doubt, do not charge**: without a ship travel event there is no ship fee, and without a map or scanner menu there is no foot fee.
- **One charge per trip** adds every skipped step: the walk, the departure, the arrival on another planet without its orbit, or in another system without an animated grav jump. Half the ship's mass (`SpaceshipPartMass` × 0.5) is added once.
- The options are stored at departure, so changing them mid-trip does not affect the fee.
- A blocked step that happens anyway is charged as an unauthorized jump.
- Unpaid credits become transit debt, collected automatically from later earnings.

### Blocking

Blocks use `InputEnableLayer`, tested in game step by step:

| Call | Effect |
|---|---|
| `EnableFastTravel(False)` on a surface | Blocks fast travel on foot |
| `EnableFarTravel(False)` + `EnableGravJump(False)` | Blocks the star map |
| `EnableFarTravel(False)` with `SetCruiseModeRequiresFarTravel(False)` | Cruise mode only, inside a system |

The layer is updated on every location change, pilot seat change, option change and game load. It is released when the mod shuts down.

### Health cost

- The game's `EnvDmg` actor value is a percentage of max health (0–100), not health points.
- The mod raises it with `DamageValue`, so the game heals it as usual (sleeping). `ModValue` would make the damage permanent.
- Damage is capped so health never drops below 10%.
- Afflictions are granted through the game's own environmental affliction system (`SQ_ENV`): its skill checks apply, except on unauthorized jumps.

### Localization pipeline

Texts are localized the way Bethesda ships its own plugins, with no manual Creation Kit work:

1. `CreationKit.exe -TagifyPlugin` and `-ExportText` extract the English texts.
2. `loc/<lang>.txt` holds one `English<TAB>translation` line per text, keyed by the English text so string IDs may change freely. A missing translation fails the build.
3. `CreationKit.exe -CompileTextExport` builds the string tables for each language.
4. `LocalizePlugin.ps1` rewrites the tagged plugin binary: it sets the Localized flag, replaces every tagged string with its string ID and converts it to a Small Master (ESM + Small flags, INCC subrecord).
5. The string tables are packed uncompressed into the plugin's BA2: compressed DLSTRINGS fail to load.

## Building from source

Requires the Starfield Creation Kit (Papyrus Compiler and Archive2). Close the Creation Kit and the game first.

1. `src\Compile.cmd`: compiles the script to `output\FastTravelRestrictions.pex`. On the first run it unzips the base game script sources from the Creation Kit (`Tools\ContentResources.zip`) into `src\Base`; they are Bethesda's and are not part of this repository.
2. `src\Localize.cmd`: builds `output\FastTravelRestrictions.esm` from `esp\FastTravelRestrictions.esp` and the string tables in `output\Strings` from `loc\<lang>.txt`.
3. `src\Pack.cmd`: packs the script and the strings into `output\FastTravelRestrictions - Main.ba2`.
4. `sfse\build.cmd` (optional): builds the Orbit Lock plugin, `sfse\build\FastTravelRestrictions.dll`. Requires Visual Studio with C++.

## Project structure

```
src/        Papyrus script, base game imports and build scripts
esp/        Plugin source (.esp), edited in the Creation Kit
loc/        Translations: one file per language, English<TAB>translation
sfse/       Orbit Lock, the optional SFSE plugin (C++)
images/     Mod page images
release/    Packaged release
```

## License

All rights reserved. Redistribution, modified versions and commercial use require the author's permission, and any permitted use must give credit. See [LICENSE](LICENSE).
