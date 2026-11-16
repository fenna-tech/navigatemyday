#!/usr/bin/env bash
# Self-contained tests for scripts/release_tag.sh.
# Builds throwaway bare "origin" repos and clones under a temp dir; touches nothing else.
# Runs the script under /bin/bash (3.2 on macOS) when available.
#
# Usage: scripts/test_release_tag.sh
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="$SCRIPT_DIR/release_tag.sh"
BASH_BIN=/bin/bash
[ -x "$BASH_BIN" ] || BASH_BIN="$(command -v bash)"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/release_tag_test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

# Isolate from the user's git config (signing, hooks, identity, templates).
export HOME="$TMP/home"
mkdir -p "$HOME"
export GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.com
export GIT_CEILING_DIRECTORIES="$TMP"

PASS=0
FAIL=0
OUT=""
RC=0
N=0

pass() { PASS=$((PASS + 1)); echo "  ok   $1"; }
fail() { FAIL=$((FAIL + 1)); echo "  FAIL $1"; [ -z "${2:-}" ] || echo "       $2"; }

assert_eq() { # name expected actual
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected '$2', got '$3'"; fi
}
assert_rc() { # name expected_nonzero|zero
  case "$2" in
    zero) [ "$RC" -eq 0 ] && pass "$1" || fail "$1" "exit $RC: $OUT" ;;
    nonzero) [ "$RC" -ne 0 ] && pass "$1" || fail "$1" "expected non-zero exit; output: $OUT" ;;
  esac
}
assert_out() { # name substring
  case "$OUT" in
    *"$2"*) pass "$1" ;;
    *) fail "$1" "output lacks '$2': $OUT" ;;
  esac
}

# new_repo: fresh bare origin + a seed clone (SEED, pushes to main) + a work clone (WORK).
new_repo() {
  N=$((N + 1))
  local d="$TMP/r$N"
  ORIGIN="$d/origin.git"
  SEED="$d/seed"
  WORK="$d/work"
  mkdir -p "$d"
  git init -q --bare "$ORIGIN"
  git -C "$ORIGIN" symbolic-ref HEAD refs/heads/main
  git init -q "$SEED"
  git -C "$SEED" checkout -q -b main
  git -C "$SEED" remote add origin "$ORIGIN"
  commit_main "base"
  git clone -q "$ORIGIN" "$WORK"
}

# commit_main <msg>: add a commit to origin/main via the seed clone.
commit_main() {
  echo "$1 $RANDOM" >> "$SEED/file.txt"
  git -C "$SEED" add file.txt
  git -C "$SEED" commit -q -m "$1"
  git -C "$SEED" push -q origin main
}

# seed_tag <tag> [annotated]: tag the current origin/main tip, then advance main by one commit.
seed_tag() {
  git -C "$SEED" tag "$1"
  git -C "$SEED" push -q origin "refs/tags/$1"
  commit_main "after $1"
}

# run_script <args...>: run in WORK, capture OUT and RC.
run_script() {
  OUT="$(cd "$WORK" && "$BASH_BIN" "$SCRIPT" "$@" 2>&1 </dev/null)"
  RC=$?
}

new_tag_of() { # prints "New tag:" value from OUT
  echo "$OUT" | sed -n 's/^New tag:  *\(v[0-9.]*\).*/\1/p'
}

origin_tags() { git -C "$ORIGIN" tag --list | sort | tr '\n' ' '; }

echo "bash: $("$BASH_BIN" --version | head -1)"

echo "first tag"
new_repo
for m in patch minor major; do
  run_script "$m" --dry-run
  assert_eq "no tags + $m -> v0.1.0" "v0.1.0" "$(new_tag_of)"
done

echo "bumps"
new_repo; seed_tag v1.0.0
run_script major --dry-run; assert_eq "v1.0.0 major -> v2.0.0" "v2.0.0" "$(new_tag_of)"
new_repo; seed_tag v0.1.0
run_script minor --dry-run; assert_eq "v0.1.0 minor -> v0.2.0" "v0.2.0" "$(new_tag_of)"
new_repo; seed_tag v0.1.1
run_script patch --dry-run; assert_eq "v0.1.1 patch -> v0.1.2" "v0.1.2" "$(new_tag_of)"
new_repo; seed_tag v1.4.7
run_script major --dry-run; assert_eq "v1.4.7 major resets minor/patch" "v2.0.0" "$(new_tag_of)"
run_script minor --dry-run; assert_eq "v1.4.7 minor resets patch" "v1.5.0" "$(new_tag_of)"

echo "tag creation (annotated, on origin/main, pushed)"
new_repo; seed_tag v0.1.0
run_script minor --yes
assert_rc "release succeeds" zero
sha_main="$(git -C "$ORIGIN" rev-parse refs/heads/main)"
assert_eq "tag exists on origin" "v0.1.0 v0.2.0 " "$(origin_tags)"
assert_eq "tag is annotated" "tag" "$(git -C "$ORIGIN" cat-file -t refs/tags/v0.2.0)"
assert_eq "tag points at origin/main" "$sha_main" "$(git -C "$ORIGIN" rev-parse 'refs/tags/v0.2.0^{commit}')"
assert_eq "tag message" "Release v0.2.0" "$(git -C "$ORIGIN" tag -l --format='%(contents:subject)' v0.2.0)"
expected_build="$(git -C "$ORIGIN" rev-list --count "$sha_main")"
assert_out "prints CI build number" "Build number:  $expected_build"

echo "ignores non-semver tags"
new_repo
for t in v1.2 release-x v1.2.3-rc1 v2 vfoo 3.0.0; do seed_tag "$t"; done
run_script patch --dry-run; assert_eq "only junk tags -> v0.1.0" "v0.1.0" "$(new_tag_of)"
seed_tag v0.3.0
run_script minor --dry-run; assert_eq "junk + v0.3.0 -> v0.4.0" "v0.4.0" "$(new_tag_of)"

echo "numeric ordering"
new_repo; seed_tag v0.9.0; seed_tag v0.10.0; seed_tag v0.2.0
run_script patch --dry-run; assert_eq "v0.10.0 beats v0.9.0" "v0.10.1" "$(new_tag_of)"
new_repo; seed_tag v2.0.0; seed_tag v10.0.0; seed_tag v9.9.9
run_script patch --dry-run; assert_eq "v10.0.0 beats v9.9.9" "v10.0.1" "$(new_tag_of)"

echo "other branch + dirty tree: tags origin/main, not HEAD, leaves tree alone"
new_repo; seed_tag v0.1.0
git -C "$WORK" checkout -q -b feature/x
echo local >> "$WORK/file.txt"; git -C "$WORK" commit -qam "local only commit"
echo staged > "$WORK/staged.txt"; git -C "$WORK" add staged.txt
echo "dirty edit" >> "$WORK/file.txt"
echo untracked > "$WORK/untracked.txt"
status_before="$(git -C "$WORK" status --porcelain)"
head_before="$(git -C "$WORK" rev-parse HEAD)"
sum_before="$(cksum < "$WORK/file.txt")"
run_script patch --yes
assert_rc "release from feature branch succeeds" zero
sha_main="$(git -C "$ORIGIN" rev-parse refs/heads/main)"
assert_eq "tag on origin/main" "$sha_main" "$(git -C "$ORIGIN" rev-parse 'refs/tags/v0.1.1^{commit}')"
if [ "$sha_main" != "$head_before" ]; then pass "tag differs from local HEAD"; else fail "tag differs from local HEAD"; fi
assert_eq "branch unchanged" "feature/x" "$(git -C "$WORK" rev-parse --abbrev-ref HEAD)"
assert_eq "HEAD unchanged" "$head_before" "$(git -C "$WORK" rev-parse HEAD)"
assert_eq "status unchanged" "$status_before" "$(git -C "$WORK" status --porcelain)"
assert_eq "file contents unchanged" "$sum_before" "$(cksum < "$WORK/file.txt")"

echo "refuses when origin/main is already tagged"
new_repo; seed_tag v0.1.0
git -C "$SEED" tag -a v0.2.0 -m "annotated" && git -C "$SEED" push -q origin refs/tags/v0.2.0
before="$(origin_tags)"
run_script patch --yes
assert_rc "refuses tagged tip" nonzero
assert_out "message says already tagged" "already tagged"
assert_eq "no new tag on origin" "$before" "$(origin_tags)"

echo "dry run creates nothing"
new_repo; seed_tag v0.1.0
before="$(origin_tags)"
run_script minor --dry-run
assert_rc "dry run exits 0" zero
assert_out "dry run says so" "Dry run"
assert_eq "no origin tag" "$before" "$(origin_tags)"
assert_eq "no local v0.2.0" "" "$(git -C "$WORK" tag --list v0.2.0)"
run_script minor --yes --dry-run
assert_rc "--yes --dry-run exits 0" zero
assert_eq "still no origin tag" "$before" "$(origin_tags)"

echo "confirmation prompt"
new_repo; seed_tag v0.1.0
OUT="$(cd "$WORK" && echo n | "$BASH_BIN" "$SCRIPT" minor 2>&1)"; RC=$?
assert_rc "answering n aborts" nonzero
assert_out "prompt text" "Create and push v0.2.0? [y/N]"
assert_eq "nothing created after n" "v0.1.0 " "$(origin_tags)"
OUT="$(cd "$WORK" && "$BASH_BIN" "$SCRIPT" minor 2>&1 </dev/null)"; RC=$?
assert_rc "no tty / EOF aborts" nonzero
OUT="$(cd "$WORK" && echo y | "$BASH_BIN" "$SCRIPT" minor 2>&1)"; RC=$?
assert_rc "answering y proceeds" zero
assert_eq "tag created after y" "v0.1.0 v0.2.0 " "$(origin_tags)"

echo "push failure removes the local tag"
new_repo; seed_tag v0.1.0
cat > "$ORIGIN/hooks/pre-receive" <<'HOOK'
#!/bin/sh
echo "rejected by test hook" >&2
exit 1
HOOK
chmod +x "$ORIGIN/hooks/pre-receive"
run_script minor --yes
assert_rc "push failure exits non-zero" nonzero
assert_eq "local tag deleted" "" "$(git -C "$WORK" tag --list v0.2.0)"
assert_eq "origin unchanged" "v0.1.0 " "$(origin_tags)"

echo "tags come from origin, not local tags"
new_repo; seed_tag v0.1.0
git -C "$WORK" fetch -q origin --tags
git -C "$WORK" tag v9.0.0 "$(git -C "$WORK" rev-parse HEAD)"
run_script patch --dry-run
assert_eq "stale local higher tag ignored" "v0.1.1" "$(new_tag_of)"
new_repo; seed_tag v0.1.0
git -C "$WORK" fetch -q origin main
git -C "$WORK" tag v0.5.0 "$(git -C "$ORIGIN" rev-parse refs/heads/main)"
run_script patch --dry-run
assert_rc "stale local tag on main SHA does not refuse" zero
assert_eq "bump from origin tags only" "v0.1.1" "$(new_tag_of)"
new_repo; seed_tag v0.1.0; seed_tag v0.2.0
git -C "$WORK" fetch -q origin --tags
git -C "$SEED" push -q origin :refs/tags/v0.2.0
run_script patch --dry-run
assert_eq "tag deleted on origin not counted" "v0.1.1" "$(new_tag_of)"
echo "ls-remote failure shows git's error"
new_repo
git -C "$WORK" remote set-url origin "$TMP/does-not-exist.git"
run_script patch --dry-run
assert_rc "unreachable origin fails" nonzero
assert_out "git stderr shown" "does-not-exist"

echo "bad invocations"
new_repo
run_script;               assert_rc "no args" nonzero
run_script bogus;         assert_rc "bad magnitude" nonzero
run_script patch --nope;  assert_rc "unknown flag" nonzero
run_script patch minor;   assert_rc "two magnitudes" nonzero
NOT_REPO="$TMP/not_a_repo"; mkdir -p "$NOT_REPO"
OUT="$(cd "$NOT_REPO" && "$BASH_BIN" "$SCRIPT" patch --dry-run 2>&1 </dev/null)"; RC=$?
assert_rc "outside a repo" nonzero
assert_out "outside-repo message" "not inside a git repository"

echo
echo "Passed: $PASS  Failed: $FAIL"
[ "$FAIL" -eq 0 ]
