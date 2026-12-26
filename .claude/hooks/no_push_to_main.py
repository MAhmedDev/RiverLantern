"""Stops a push that would change main directly: changes reach main through a pull request (the user, 26 December 2026).
A reminder against slips, not a lock: that would be branch protection on GitHub. Follows cd, checkout and switch within one command line."""
import json, os, re, shlex, subprocess, sys

BEFORE = {"sudo", "env", "time", "timeout", "command", "nohup", "then", "do", "else", "!", "{"}
WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace"}


def commands(line):
    """The single commands of a line, each as a list of words. Quoted text and heredocs stay out of it."""
    line = re.sub(r"<<-?\s*(['\"]?)(\w+)\1([^\n]*)\n.*?\n\s*\2(?=\s|$)", r"\3", line, flags=re.S).replace("\\\n", " ").replace("\n", " ; ")
    lexer = shlex.shlex(line, posix=True, punctuation_chars=True)
    lexer.whitespace_split, lexer.commenters = True, ""
    try:
        tokens = list(lexer)
    except ValueError:                                      # a quote that does not close
        tokens = re.sub(r"(&&|\|\||[;|])", r" \1 ", line).split()
    words, skip = [], False
    for t in tokens:
        if skip:
            skip = False
        elif re.fullmatch(r"[<>&|]*[<>][<>&|]*", t):         # 2>&1, > file
            skip = True
            if words and words[-1].isdigit():
                words.pop()
        elif re.fullmatch(r"[();|&]+", t):
            yield words
            words = []
        else:
            words.append(t)
    yield words


def git(where, *args):
    run = subprocess.run(["git", "-C", where, *args], capture_output=True, text=True)
    return run.stdout.strip() if run.returncode == 0 else ""


def pushes_main(line, where):
    switched = None                                          # the branch this line has changed to
    for words in commands(line):
        while words and (words[0] in BEFORE or re.match(r"\w+=|\d", words[0])):
            words = words[1:]
        if words[:1] == ["cd"]:
            where, switched = os.path.join(where, os.path.expanduser(words[1] if len(words) > 1 else "~")), None
        if not words or os.path.basename(words[0]) != "git":
            continue
        there, i = where, 1
        while i < len(words) and words[i].startswith("-"):
            if words[i] == "-C" and i + 1 < len(words):
                there = os.path.join(there, os.path.expanduser(words[i + 1]))
            i += 2 if words[i] in WITH_VALUE else 1
        what, rest = (words[i] if i < len(words) else ""), words[i + 1:]
        names = [w for w in rest if not w.startswith("-")]
        if what in ("checkout", "switch") and names and "--" not in rest:
            if {"-b", "-B", "-c", "-C", "--create"} & set(rest) or git(there, "branch", "-a", "--list", names[0], "origin/" + names[0]):
                switched = names[0]
        if what != "push":
            continue
        targets = [n.lstrip("+").split(":")[-1].removeprefix("refs/heads/") for n in names[1:]]
        if (not targets and "--tags" not in rest) or "HEAD" in targets or "@" in targets:
            targets.append(switched if switched and there == where else git(there, "branch", "--show-current"))
        if "main" in targets or "--all" in rest or "--mirror" in rest:
            return True
    return False


if __name__ == "__main__":
    event = json.load(sys.stdin)
    if pushes_main(event.get("tool_input", {}).get("command", ""), event.get("cwd", ".")):
        print("Nothing goes straight to main: push a branch and open a pull request.", file=sys.stderr)
        sys.exit(2)
