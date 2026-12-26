---
name: browser-build
description: Build RiverRivals for the browser and check it in a real Chrome. Use after changes to shaders, materials, textures, models, loading or keyboard shortcuts, when something looks different in the browser than on the computer, and before the web version is shared.
---
# The browser version

    tools/build_web.sh                                     into build/web, about 15 s once everything is imported
    WEB_OUT=build/web_try tools/build_web.sh               leaves a build alone that somebody is playing
    node tools/web_shot.mjs build/web <folder> "hero=gaetano&auto=1&town=kinshasa&seed=3" 35 60

The last line serves the build on a free port, opens it in a Chrome without a window, saves a picture after 35 and 60 seconds, prints what
the page reports as errors, and closes everything again. Do one run per city; they can run side by side.
Do not stop or replace a server you did not start: another session may be using port 8060.

Compare with the picture of the same moment on the computer. That a shader compiles is not enough: look whether the thing is there at all.

## What goes wrong only here

- A new shader includes `view/screen.gdshaderinc`: `IN()` round colours it reads, `OUT_...` at its end. Otherwise it is dark and garish.
- There is room for 256 objects with values of their own (`instance uniform`). The ones after that silently read 0: the oven fires were invisible. Give a rare thing its own material, and use `Creatures.still()` for what never moves.
- Every shader a match draws with is listed in `view/warmup.gd`, or the match stutters when it first appears.
- No more than 12 textures in one shader. `build_web.sh` refuses more.
- Reading the depth picture costs a copy of the whole screen. Do without under `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`.
- OpenGL on the virtual screen runs without the graphics card and takes minutes. Do not test the browser look that way.
- No shortcut may need Ctrl, Cmd or Alt: the browser would close the tab (`view/tab_guard.gd`).
- Models and sounds only Iquitos and Kinshasa need go into the second pack: the `LATER` list in `tools/web_project.py`.
