# Star Skiff

Run `bk demo`. Use the arrows to collect stars and dodge rocks. **R** restarts,
**Esc** quits. Saving [game code](baursak/game/init.lua) reloads it and keeps
your flight in progress.

**F5** reloads, **F6** runs `bk check`, and **F7** builds the [report](report.typ).
Use `bk demo check,report` to start both tasks in the background.

The first run builds the Lua 5.5 raylib module with Cargo, CMake, a C compiler,
libclang and GLFW. Use trusted scripts only. Native pointers and resource
lifetimes follow the C API.
