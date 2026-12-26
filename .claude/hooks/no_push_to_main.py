"""Stops a push that would change main directly: changes reach main through a pull request (the user, 26 December 2026).
A reminder against slips, not a lock: that would be branch protection on GitHub."""
import json, re, shlex, subprocess, sys

event = json.load(sys.stdin)
for part in re.split(r"&&|\|\||[;\n|]", event.get("tool_input", {}).get("command", "")):
    try:
        words = shlex.split(part)
    except ValueError:
        words = part.split()
    if "git" not in words or "push" not in words[words.index("git"):]:
        continue
    g = words.index("git"); p = words.index("push", g)
    names = [w for w in words[p + 1:] if not w.startswith("-") and not re.match(r"\d*>", w)]
    targets = [n.lstrip("+").split(":")[-1].removeprefix("refs/heads/") for n in names[1:]]
    if not targets or "HEAD" in targets:       # the branch one is on
        where = words[words.index("-C", g, p) + 1] if "-C" in words[g:p] else event.get("cwd", ".")
        targets.append(subprocess.run(["git", "-C", where, "branch", "--show-current"], capture_output=True, text=True).stdout.strip())
    if "main" in targets or "--all" in words or "--mirror" in words:
        print("Nothing goes straight to main: push a branch and open a pull request.", file=sys.stderr)
        sys.exit(2)
