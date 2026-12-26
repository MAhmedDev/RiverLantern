---
name: pull-request
description: Bring finished work into main through a pull request. Only when the user asked for a pull request or typed the command.
disable-model-invocation: true
argument-hint: "[what it is about]"
---
# Pull request: $ARGUMENTS

Only go on if the user asked for this: it pushes the branch and opens the pull request. If you got here on your own, stop and ask. Merging is always left to the user.

1. `git status`: only your own changes, staged by name. `AGENTS.md`, voices (`audio/voice`, `audio/originals`) and models stay out.
2. On `main`? Make a branch first. Fetch, and bring `origin/main` into the branch if it has moved.
3. `tools/test.sh <log folder>` says ALL GOOD on exactly this state. For anything visible: pictures, old and new.
4. Commit with a sentence that says what changed for the player.
5. Push the branch, then `gh pr create --base main`. In the text: what changed, what was tested with which result, what is still wrong or was not checked.
6. Give the user the link.

After the merge, in the same session: compare the pull request's head with yours, fast-forward the local `main`, remove your own worktree and branch. If models changed, say that `tools/build_models.sh` has to run.
