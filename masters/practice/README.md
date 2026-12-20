# Baursak 3D Live Demo

Run `bk demo`. All assets and Lua modules hot-reload automatically while the 3D scene stays open.

## Interactive Objects

Click any 3D object on stage to open its source project in the matching external application, then save to see or hear the live hot reload:

| Object | Source | External App | Pipeline (`assets` Lua module) |
| --- | --- | --- | --- |
| **Blender Model** (`Totem`) | [scene.blend](assets/models/scene.blend) | Blender | `assets.blender.glb` |
| **Aseprite 3D Texture** (`SpriteCube`) | [mascot.aseprite](assets/sprites/mascot.aseprite) | Aseprite | `assets.aseprite.atlas` (animated UV sub-rect on 3D mesh) |
| **FamiStudio Audio** (`Speaker`) | [demo.fms](assets/audio/demo.fms) | FamiStudio | `assets.famistudio.inspect` + `export` (music & SFX) |
| **GLSL Shader** (`ShaderOrb`) | [scene.fs](assets/shaders/scene.fs), [common.glsl](assets/shaders/common.glsl) | Text editor | `assets.glsl.validate` (with `#include` depfiles) |

## Controls

- **Left-click** an object — open its source project in Blender, Aseprite, FamiStudio, or your editor
- **Right-click** `SpriteCube` or **Tab** — switch Aseprite animation tag (`Idle` / `Wave`)
- **Right-click** `Speaker` or **M** — mute / unmute FamiStudio audio (**Space** plays SFX, **N** switches music track)
- **Right-drag** or **Arrows / WASD** — orbit camera; **Scroll** — zoom; **R** — reset camera
- **F5** — force reload Lua & assets; **F6** — run `bk check`; **F7** — build [report.typ](report.typ); **Esc** — quit

## Tasks

- `bk --doctor` — verify `cargo`, `cmake`, compiler, `blender`, `glslangValidator`, `FamiStudio`, and `typst`
- `bk assets` — build all models, sprites, shaders, and audio into `build/assets/`
- `bk demo` — build assets and start the live 3D showcase
- `bk check` — verify native `raylib`, `assets` (`asset-pipeline-lua`), and `baursak/game/*.lua` modules

The first run builds both `raylib.so` and `assets.so` via [baursak/native/build.lua](baursak/native/build.lua).
