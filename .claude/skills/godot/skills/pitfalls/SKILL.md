---
name: pitfalls
description: Traps of working on a Godot 4 game from the command line, without the editor. Use when a headless run hangs or prints nothing, a new class_name is unknown, a picture stays black, an asset does not change, or a script test never ends.
---
# Godot from the command line

- **A new `class_name` is unknown** until the project was imported: `godot --headless --path . --import`. The same after a new texture or sound.
- **Script errors do not fail the run.** Search the output for `SCRIPT ERROR`, `Parse Error`, `SHADER ERROR` and `Failed to load`; do not trust the exit code.
- **`--headless` draws nothing.** Pictures need a screen, a virtual one will do (`xvfb-run`). Vulkan can still use the graphics card there; OpenGL (`--rendering-method gl_compatibility`) falls back to the processor and may take minutes.
- **A script run with `-s` extends `SceneTree`** and lives until `quit()`. Put a `timeout` in front of every run.
- **Two runs of one project** share `user://`. Give each its own `XDG_DATA_HOME` when they write.
- **Do not import twice at the same time** in one project folder. Runs that only read can go side by side.
- **Changing a resource in code changes it for everybody** who loaded it: `duplicate()` first.
- **A function with `await` in it** hands back to its caller at the first wait, unless the caller awaits it too.
- **Sound:** `--audio-driver Dummy` on a machine without speakers.
- **Even pictures of motion:** `--fixed-fps 60` ties the game's time to the pictures instead of the clock.
- **`.uid` files belong in git**, next to their script. `.godot/` does not.
