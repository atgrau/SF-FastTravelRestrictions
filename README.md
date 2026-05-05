# Fast Travel Restrictions

Disables fast travel between destinations within the same star system. Cruise mode will be required to navigate between these locations.

## Features

- Fast travel blocked on foot and inside locations — you must be in orbit aboard your ship
- Intra-system fast travel disabled by default — cruise mode required to reach planets, moons and space stations within the same system
- Pilot seat required by default to fast travel — can be disabled to allow fast travel from anywhere on your ship
- Cruise mode can optionally require at least one pip allocated to the grav drive
- Grav jumping from the cockpit works normally
- Attempting a land via the star map without being in orbit results in death (black screen + warning message)
- All restrictions configurable independently via the in-game Gameplay Options menu

## Gameplay Options

All options are configurable from the in-game Gameplay Options menu:

| Option | Default | Description |
|---|---|---|
| Enable Mod | On | Enable or disable the mod entirely |
| Restrict Local System Travel | On | Disables fast travel between destinations within the same star system |
| Require Pilot Seat | On | Fast travel requires being seated in the pilot seat |
| Cruise Mode Requires Grav Drive | Off | Cruise mode requires at least one pip allocated to the grav drive |

## Installation

1. Copy `FastTravelRestrictions.esp` to:
   `C:\Program Files (x86)\Steam\steamapps\common\Starfield\Data\`
2. Copy `FastTravelRestrictions.pex` to:
   `C:\Program Files (x86)\Steam\steamapps\common\Starfield\Data\Scripts\`

## Building from source

Requires the Papyrus Compiler from the Starfield Creation Kit.

Run each step manually:
- `src\Compile.cmd` — compile the script → `output\FastTravelRestrictions.pex`
- `esp\Pack.cmd` — pack the `.pex` into `output\FastTravelRestrictions - Main.ba2`

## Project structure

```
src/                  Papyrus source script and Starfield base imports
esp/                  ESP plugin
images/               Mod thumbnail and title images
```

## License

[MIT](https://opensource.org/licenses/MIT)
