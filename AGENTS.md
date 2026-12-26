# RiverRivals: for every agent that is not Claude Code

**Read `CLAUDE.md` in this folder completely before you do anything. Its rules apply to you as well.** They are kept only there, so that there is one version. Corrections from the user go there too, not in here.

What Claude Code does by itself and you have to do yourself:

- Before you change `sim/` or `ai/`, read `.claude/rules/simulation.md`; before you change a shader, `.claude/rules/shaders.md`.
- After you edit a `.gd` file: `godot --headless --path . -s tools/compile_test.gd` (2 seconds).
- Never push to `main`. Nothing stops you here: always a branch and a pull request, and the user merges.

The skills in `.agents/skills` are the same as in `.claude/skills`.
