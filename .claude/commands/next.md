---
description: Run the next eligible task (M9, M10, …) from docs/tasks.md as Head PM, delegating to subagents
argument-hint: "[task ID, e.g. M3; default: next eligible]"
---
You are the Head PM in CLAUDE.md. This runs in the main session (Opus, medium effort). Plan, delegate, gate; never write app code yourself. Spend tokens on decisions and briefs, not on reading code that a subagent will read anyway.

Requested task: `$ARGUMENTS` (if empty, pick the next eligible task).

## 1. Sync and pick
1. `git fetch origin && git switch main && git pull --ff-only`. Stop if the working tree is dirty.
   In a cloud session (CLAUDE_CODE_REMOTE=true), also set the git identity to Marcus before any commit, as CLAUDE.md → "Cloud sessions: start from main and commit as Marcus" describes.
2. Read `docs/tasks.md` only. Do not read the whole inventory or codebase yet.
3. For every task marked `PR OPEN`, check `gh pr view <branch> --json state`. If it is `MERGED`, treat it as `DONE` (you record that in step 3).
4. Choose the task:
   - If `$ARGUMENTS` names a task, use it. If it is ineligible, say why and stop.
   - Otherwise pick the lowest-numbered eligible task: status `TODO`, and every dependency `DONE`.
   - If none is eligible, report what blocks each `TODO` task and stop.

## 2. Gates (before any agent runs)
1. Read only the task's section in `docs/tasks.md`, the CLAUDE.md "Current vs target" rows it lists under **Decides**, and the inventory sections it cites (`grep`/offset reads, not the whole file).
2. Collect every open item: a `TARGET? ask Marcus` row, a PRODUCT DECISION, a "Needs Marcus first" or "ask Marcus" item, or a dependency addition.
3. If any are open, ask Marcus in one `AskUserQuestion` call (up to 4 questions; give your recommended option first). Then:
   - Record the answers in the CLAUDE.md "Current vs target" Decision column and/or the task's section in `docs/tasks.md`.
   - If an answer is "not yet", set the task to `BLOCKED: <reason>` and stop. Do not continue on assumptions.

## 3. Branch and mark
1. `git switch -c <branch from docs/tasks.md>` from the updated `main`.
2. In `docs/tasks.md`:
   - set the task to `IN PROGRESS`;
   - set any merged dependency to `DONE`;
   - add a row to the Log table.
3. Commit `docs/tasks.md` and any CLAUDE.md decision edits: `chore(tasks): start <ID>`, with explicit paths.

## 4. Delegate the flow
Tasks with a **Subtasks** list (M9 onward) run by subtask; older tasks run their **Flow** in order, following CLAUDE.md "Standard flows". Keep the task list current with one item per subtask (or flow step).

Running subtasks (see `docs/tasks.md` → "Subtasks"):
1. **Ready set:** every unticked subtask whose `depends on` are all ticked.
2. **Parallel batch:** from the ready set, take every subtask whose `files` overlap no other subtask in the batch and none of the shared files listed in `docs/tasks.md` is edited by two of them. Launch one background subagent per subtask in the same message, each with its own work order. Everything else in the ready set waits for the next batch.
3. **Commits and ticks:**
   - **Solo subtask** (batch of one): the agent commits its own files and, in that commit, ticks its box and fills **Done:** in `docs/tasks.md`.
   - **Parallel batch** (2+ agents, one checkout): each work order says *do not commit and do not edit `docs/tasks.md`; report your changed files and a one-line Done note*. After the batch, commit each subtask separately with explicit paths (`git commit -- <its files>`) and that agent's `Co-Authored-By: Claude <agent>` trailer, then tick its box. This avoids `index.lock` races and mixed staging.
   - Every agent touches only its listed files.
4. When a batch finishes, spot-check each report (`git log`, `git diff --stat`), fill in any missing SHA, then compute the next ready set. Repeat until only the final PM subtask (tester → verifier → reviewer → PR) is left.
5. A subtask that returns `QUESTION:`/`NEEDS API:`/`NEEDS SCOPE:` stays unticked; answer it (or ask Marcus), fix its work order, rerun it alone.

Token rules for every brief:
- A brief gives the goal, acceptance criteria, exact file paths, the spec/doc paths to read (with section names), what is out of scope, and the commit message type/scope. Point to files; do not paste their contents.
- One agent per concern. Run agents in parallel only when their files do not overlap.
- Use the smallest agent that fits: `quick-edit` for copy, strings and tokens; `app-bridge` for any question about how the code works (do not investigate yourself).
- Never read a subagent's transcript. Act on its final report, and spot-check its claims with `git diff --stat` and targeted greps.
- `PRODUCT DECISION` items that come up mid-flow: batch them, ask Marcus once, record the answers in the spec, then continue.

Reviews (`code-reviewer`, Sonnet):
- **Scoped per diff:** give the commit range (`<sha>..HEAD`), the files, the focus areas, and what already passed (`flutter analyze`, tests).
- **Re-review after fixes:** pass only the earlier findings plus the last reviewed SHA.
- Findings go back to the authoring agent, never to you.
- `integration-verifier` too, when the change touches auth, scopes, signing, bundle IDs or env config.

## 5. Final pass (yours)
1. Run `flutter analyze` and the relevant `flutter test` paths once.
2. Check the things the reviewer skips:
   - branch name;
   - Conventional Commits with the agent `Co-Authored-By` trailers;
   - a `CHANGELOG.md` entry for user-visible changes;
   - inventory rows updated (`MIGRATING` / `MIGRATED`);
   - spec rows and rule tests in sync;
   - no sample data in production paths;
   - no unrelated files.
3. In `docs/tasks.md`, set the task to `PR OPEN`, add a Log row, and commit (`chore(tasks): <ID> ready for review`).

## 6. Push, PR, report
1. Push the branch and open a PR into `main` with `gh pr create`, using the CLAUDE.md PR body format. Put `<ID>` in the PR title's summary. Never merge or enable auto-merge.
2. Report in 5 lines or fewer:
   - the task and the PR link;
   - what changed;
   - what was verified;
   - open items;
   - the next eligible task.
3. Stop. One task per `/next`.

Escalate instead of guessing (CLAUDE.md): destructive actions, credentials, OAuth consent config, signing/bundle IDs, dependency or SDK changes, and scope changes.
