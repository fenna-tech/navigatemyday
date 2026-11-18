---
name: next
description: Start the next ready task in docs/tasks.md or docs/beta-tasks.md.
argument-hint: "[task ID, e.g. R10; default: next ready]"
disable-model-invocation: true
---
Pick the next task and start it. If `$ARGUMENTS` names a task, use that ID and go to step 4.

0. **Sync:** run `git fetch origin` first. Read the queue from `origin/main`, never the working tree (the checkout may be on another session's branch): `git show origin/main:docs/tasks.md` and `git show origin/main:docs/beta-tasks.md`.

1. **List candidates** in Queue-table order, `docs/tasks.md` first then `docs/beta-tasks.md`: `{ git show origin/main:docs/tasks.md; git show origin/main:docs/beta-tasks.md; } | grep -nE "^\| [A-Z]+[0-9]+ \|"` (do not read the whole file).
2. **Skip** any task that is not `TODO`, whose dependencies are not all `DONE` (or `PR OPEN` with a merged PR: check `gh pr view <branch> --json state`), or that shares files with a task `IN PROGRESS`. A dependency can live in either file (e.g. BT2 depends on B1 in `docs/tasks.md`).
3. Take the **first** remaining one. If none is ready, report each blocked task in one line (`R10: waits on R9 (PR OPEN, PR #40 not merged)`) and stop.
4. Say which ID you picked. Then read `.claude/skills/task/SKILL.md` and follow it from step 2 with that ID. Step 3 decides whether to start here (a fresh session) or hand off to a new one.
