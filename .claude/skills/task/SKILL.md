---
name: task
description: Start one task from docs/tasks.md or docs/beta-tasks.md by ID after verifying its dependencies.
argument-hint: "[task ID, e.g. R10] [here]"
disable-model-invocation: true
---
Start the task named by the first word of **$ARGUMENTS** (the ID). Follow CLAUDE.md for mode, limits and the project overrides. The queue is `docs/tasks.md` (M/R/B/C/D series) and `docs/beta-tasks.md` (BT series, beta releases), not `tasks/*-tasks.md`.

## 1. Find it
- Start with `git fetch origin`. Then grep the Queue row (branch, dependencies, status) in `git show origin/main:docs/tasks.md` and `git show origin/main:docs/beta-tasks.md` with `^| <ID> |`, then grep `^### <ID>:` in the same two files and read only that section. "The task's file" is the one that holds its row. Never read the queue from the working tree: another session may have a different branch checked out.
- Not found, or no ID given: stop and say so.

## 2. Verify it can start (all must pass)
1. **Dependencies:** every task in its "Depends on" column is `DONE`, or `PR OPEN` with its PR merged into `main` (`gh pr view <branch> --json state`; `MERGED` counts, and you record it as `DONE` in step 4). An open PR does not count. Never stack on an unmerged branch.
2. **Status** is `TODO`. If it is `IN PROGRESS` or `PR OPEN`, report who has it and stop. `BLOCKED` → report the reason and stop.
3. **Session limit:** count tasks `IN PROGRESS` in the Queue tables of both files. Fewer than 2 in total, counting this one (Marcus's limit; local and cloud sessions both count, subagents don't).
4. **Independence** (when another task is running): no shared files or Figma frames between the two tasks' subtasks, and none of the shared files listed in `docs/tasks.md` → Subtasks. Otherwise queue it.
5. **Ready inputs:** acceptance criteria present; every `TARGET? ask Marcus` row, `PRODUCT DECISION`, "Needs Marcus first" and dependency addition answered; an APPROVED integration plan if it adds or changes an integration; design passes done if it builds UI from Figma.

If any check fails: report `BLOCKED: <ID>` with each failing check and what unblocks it (e.g. "R9 PR OPEN, PR #40 not merged"), suggest `/next`, and stop. Change nothing. Open decisions in check 5: ask Marcus in one `AskUserQuestion` call (up to 4 questions, recommended option first), record the answers in CLAUDE.md → "Current vs target" and/or the task's section, then continue; a "not yet" sets the task to `BLOCKED: <reason>` and stops.

## 3. Fresh session or hand off
Start here only if this session is fresh: this command is the first thing in it, or `$ARGUMENTS` contains `here`. Otherwise change nothing and reply with the handoff, then stop:
- local: run `/clear`, then `/task <ID>`; or open a new terminal with `claude "/task <ID>"`
- cloud: open a cloud session on the repo with the prompt `/task <ID>`

## 4. Start it
1. Branch from an up-to-date `main` with the branch name from the Queue table: `git fetch origin && git switch main && git pull --ff-only && git switch -c <branch>` (in a worktree session: `git switch -c <branch> origin/main`). In a cloud session, set the git identity to Marcus first (CLAUDE.md → Git and PRs).
2. In the task's file (`docs/tasks.md` or `docs/beta-tasks.md`): set the task to `IN PROGRESS`, set merged dependencies to `DONE`, add a Log row. Commit it with any CLAUDE.md decision edits: `chore(tasks): start <ID>`, explicit paths.
3. Break the task into subtasks if it has none: `<ID>-1`, `<ID>-2`…, one agent and one role each, at most ~3 files, in the subtask format of the task's file (`docs/tasks.md` or `docs/beta-tasks.md`). Commit them with the start commit.
4. Read `.claude/PM-routing.md` if it is not already in context. Write the contract. Delegate subtasks in pipeline order: independent subtasks (no overlapping files, no shared file edited by two) in parallel, dependent ones in sequence. Every work order says `Commit: yes`. Tick each subtask box and fill in **Done:** with the SHA when its agent reports.
5. Finish: full QA → final-reviewer `READY` → push → open the PR with its title and body (CLAUDE.md → Git and PRs). Set the task to `PR OPEN`, add a Log row with the PR link, commit `chore(tasks): <ID> ready for review` and push.
6. End the session with the result and the next step: `/next` in a fresh session.
