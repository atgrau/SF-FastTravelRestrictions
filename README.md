# Fast Travel Restrictions

A Starfield mod that restricts fast travel: the player can only use fast travel when seated in the pilot seat of their ship while in space.

## Features

- Blocks fast travel on foot and inside locations
- Blocks star map travel (far travel / intra-system) unless the option is enabled
- Grav jumping from the cockpit works normally
- Attempting a land without being in orbit results in death (with a black screen and a warning message)
- Enable/disable the mod and far travel independently via the in-game Gameplay Options menu
- Early-game bypass: far travel remains available until cruise mode is unlocked

## Installation

1. Copy `FastTravelRestrictions.esp` to:
   `C:\Program Files (x86)\Steam\steamapps\common\Starfield\Data\`
2. Copy `FastTravelRestrictions.pex` to:
   `C:\Program Files (x86)\Steam\steamapps\common\Starfield\Data\Scripts\`

## Building from source

Requires the Papyrus Compiler from the Starfield Creation Kit.

Run each paso manualmente:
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
