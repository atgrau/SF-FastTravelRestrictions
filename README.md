# Fast Travel Restrictions

![Fast Travel Restrictions 3.0](images/title_3.0.png)

Fast travel has a cost. Skipping the walk, the takeoff or space travel can be charged in credits or health, or blocked. Five modes, from Permissive to Simulation, in Gameplay Options.

> Every jump through the Settled Systems is logged by your ship's nav beacon. Skipping launch clearance, orbital approach or a proper grav jump costs the Transit Authority extra traffic control, and they bill you for it. Can't pay? It goes on your transit record until you can.

## Shortcuts

- **On foot**: fast traveling to another point on the planet while outside your ship.
- **Takeoff**: leaving the surface without taking off yourself from the pilot seat.
- **Space travel**: reaching another planet without passing through its orbit, or another system without the grav jump animation.

Grav jumps with the animation (seated in the pilot seat, in space) are always free.

## Gameplay Options

Gameplay Options > Fast Travel Restrictions:

| Option | Values | Default |
|---|---|---|
| Fast Travel Mode | Permissive, Streamlined, Realistic, Immersive, Simulation | Streamlined |
| Fast travel cost | Credits, Health | Credits |
| Notifications | Shown, Hidden | Shown |

### Modes

| Mode | On foot | Takeoff | Space travel | XP bonus |
|---|---|---|---|---|
| Permissive | Free | Free | Free | 0% |
| Streamlined | Free | Charged | Charged | 2% |
| Realistic | Charged | Charged | Charged | 4% |
| Immersive | Blocked | Blocked | Charged | 6% |
| Simulation | Blocked | Blocked | Blocked | 8% |

- **Immersive**: go to your ship and take off yourself.
- **Simulation**: you can only fast travel seated in the pilot seat. To reach other planets or systems, fly in cruise mode or use the grav jump.

### Cost

One charge per trip, adding every shortcut you skipped.

| Shortcut | Credits | Health |
|---|---|---|
| On foot | 500 credits | 25% affliction chance, no environmental damage |
| Takeoff | 500 credits | 5–10% environmental damage |
| Another planet | 1000 credits + cargo | 10–20% environmental damage, 50% affliction chance |
| Another system | 2000 credits + cargo | 20–30% environmental damage, 75% affliction chance |
| Unauthorized jump | 10,000 credits + cargo | 1–3 afflictions, environmental damage down to 10% health |

- **Cargo**: half your ship's max cargo capacity, once per trip.
- **Credits**: what you cannot pay becomes transit debt, collected automatically once you have credits again.
- **Health**: never lethal. Environmental damage heals as usual (sleeping, for one). The mod applies it even when the game's environmental damage option is off.
- **Unauthorized jump**: if the game lets you skip a blocked step, it counts as an unauthorized jump.

### Notifications

Shows or hides the fee, debt and health notices. When hidden, only the game's own credits notice appears. The environmental damage flash always plays.

## Help

The game's Help menu has a Fast Travel Restrictions entry with all of the above.

## Languages

English, Spanish, French, German and Italian.

## Installation

Copy both files from `Data` to the game's `Data` folder and enable the plugin:

- `FastTravelRestrictions.esm`
- `FastTravelRestrictions - Main.ba2`

SFSE is not needed. As with any mod not from Creations, achievements are disabled.

## Uninstallation

Set Fast Travel Mode to Permissive, save, then remove both files.

## Building from source

Requires the Starfield Creation Kit (Papyrus Compiler and Archive2). Close the Creation Kit and the game first.

1. `src\Compile.cmd`: compiles the script to `output\FastTravelRestrictions.pex`. On the first run it unzips the base game script sources from the Creation Kit (`Tools\ContentResources.zip`) into `src\Base`; they are Bethesda's and are not part of this repository.
2. `src\Localize.cmd`: builds `output\FastTravelRestrictions.esm` from `esp\FastTravelRestrictions.esp` and the string tables in `output\Strings` from `loc\<lang>.txt`.
3. `src\Pack.cmd`: packs the script and the strings into `output\FastTravelRestrictions - Main.ba2`.

## Project structure

```
src/        Papyrus script, base game imports and build scripts
esp/        Plugin source (.esp), edited in the Creation Kit
loc/        Translations: one file per language, English<TAB>translation
images/     Mod page images
release/    Packaged release
```

## License

All rights reserved. Redistribution, modified versions and commercial use require the author's permission, and any permitted use must give credit. See [LICENSE](LICENSE).
