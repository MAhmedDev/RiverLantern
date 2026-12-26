"""After an edit to a .gd file: lets Godot compile it (about a second) and tells Claude what is wrong with it. Silent when all is well,
when the file is not part of a Godot project, or when Godot is not installed. GODOT=/path/to/godot chooses another one."""
import json, os, shutil, subprocess, sys

path = json.load(sys.stdin).get("tool_input", {}).get("file_path", "")
godot = os.environ.get("GODOT") or shutil.which("godot")
if not path.endswith(".gd") or not os.path.isfile(path) or not godot:
    sys.exit(0)
root = os.path.dirname(os.path.abspath(path))
while not os.path.exists(os.path.join(root, "project.godot")):
    up = os.path.dirname(root)
    if up == root:
        sys.exit(0)
    root = up
if not os.path.isdir(os.path.join(root, ".godot")):      # never imported: names of other scripts are not known yet
    sys.exit(0)
try:
    run = subprocess.run([godot, "--headless", "--path", root, "--check-only", "-s", os.path.relpath(path, root)], capture_output=True, text=True, timeout=25)
except (subprocess.TimeoutExpired, OSError):
    sys.exit(0)
lines = (run.stdout + run.stderr).splitlines()
bad = [i for i, l in enumerate(lines) if "Parse Error" in l or "Compile Error" in l]
if bad:
    out = []
    for i in bad[:8]:
        out += [l.strip() for l in lines[i:i + 2]]
    print("%s does not compile:\n%s\nIf it names a class from a file you have just made, run once: godot --headless --path . --import" % (os.path.relpath(path, root), "\n".join(out)), file=sys.stderr)
    sys.exit(2)
