#!/usr/bin/env bash
# Create and push the next release tag (vMAJOR.MINOR.PATCH) on origin/main.
#
# Pushing the tag triggers .github/workflows/ios-testflight.yml, which builds
# and uploads to TestFlight. See docs/release.md.
#
# Usage: scripts/release_tag.sh major|minor|patch [--yes] [--dry-run]
#
# - Always tags the resolved SHA of origin/main, whatever branch is checked out
#   and whether or not the working tree is dirty. It never checks anything out
#   and never modifies the working tree.
# - Compatible with macOS bash 3.2 and BSD tools.
set -euo pipefail

SEMVER_RE='^v[0-9]+\.[0-9]+\.[0-9]+$'

usage() {
  cat >&2 <<USAGE
Usage: $(basename "$0") major|minor|patch [--yes] [--dry-run]

  major|minor|patch  which part of the highest vX.Y.Z tag to bump
                     (first tag is v0.1.0 whatever you pass)
  --yes              do not ask for confirmation
  --dry-run          print the plan and exit without creating anything
USAGE
}

die() {
  echo "error: $*" >&2
  exit 1
}

magnitude=""
assume_yes=0
dry_run=0

while [ $# -gt 0 ]; do
  case "$1" in
    major|minor|patch)
      [ -z "$magnitude" ] || { usage; die "magnitude given twice"; }
      magnitude="$1"
      ;;
    --yes|-y) assume_yes=1 ;;
    --dry-run) dry_run=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; die "unknown argument: $1" ;;
  esac
  shift
done

if [ -z "$magnitude" ]; then
  usage
  die "missing magnitude (major, minor or patch)"
fi

git rev-parse --git-dir >/dev/null 2>&1 || die "not inside a git repository"
git remote get-url origin >/dev/null 2>&1 || die "no 'origin' remote configured"

echo "Fetching origin/main..."
fetch_err="$(git fetch --no-tags origin main 2>&1 >/dev/null)" \
  || { echo "$fetch_err" >&2; die "git fetch origin main failed"; }

# Tags come from origin itself, never from local tags (which may be stale).
ls_err_file="$(mktemp "${TMPDIR:-/tmp}/release_tag_ls.XXXXXX")"
trap 'rm -f "$ls_err_file"' EXIT
remote_raw="$(git ls-remote --tags origin 'refs/tags/v*' 2>"$ls_err_file")" \
  || { cat "$ls_err_file" >&2; die "git ls-remote --tags origin failed"; }
# Lines "<sha>\t<ref>"; keep only semver refs. Peeled ("^{}") lines carry the commit
# of annotated tags.
remote_tags="$(echo "$remote_raw" | sed -n 's|^\([0-9a-f]*\)[[:space:]]refs/tags/\(.*\)$|\1 \2|p' |
  awk '{ t=$2; sub(/\^\{\}$/, "", t); print $1, t, ($2 ~ /\^\{\}$/ ? "peeled" : "ref") }' |
  grep -E " v[0-9]+\.[0-9]+\.[0-9]+ (peeled|ref)$" || true)"
tag_names="$(echo "$remote_tags" | awk 'NF { print $2 }' | sort -u)"

sha="$(git rev-parse --verify --quiet "refs/remotes/origin/main^{commit}")" \
  || die "origin/main not found after fetch"
subject="$(git log -1 --format=%s "$sha")"

# Highest vX.Y.Z tag, compared numerically per component (no sort -V).
cur_major=-1
cur_minor=-1
cur_patch=-1
current_tag=""
while IFS= read -r tag; do
  [ -n "$tag" ] || continue
  IFS=. read -r t_major t_minor t_patch <<EOF2
${tag#v}
EOF2
  t_major=$((10#$t_major))
  t_minor=$((10#$t_minor))
  t_patch=$((10#$t_patch))
  if [ "$t_major" -gt "$cur_major" ] ||
     { [ "$t_major" -eq "$cur_major" ] && [ "$t_minor" -gt "$cur_minor" ]; } ||
     { [ "$t_major" -eq "$cur_major" ] && [ "$t_minor" -eq "$cur_minor" ] &&
       [ "$t_patch" -gt "$cur_patch" ]; }; then
    cur_major=$t_major
    cur_minor=$t_minor
    cur_patch=$t_patch
    current_tag="$tag"
  fi
done <<EOF2
$(echo "$tag_names" | grep -E "$SEMVER_RE" || true)
EOF2

if [ -z "$current_tag" ]; then
  new_tag="v0.1.0"
  current_label="(none)"
else
  current_label="$current_tag"
  case "$magnitude" in
    major) new_tag="v$((cur_major + 1)).0.0" ;;
    minor) new_tag="v${cur_major}.$((cur_minor + 1)).0" ;;
    patch) new_tag="v${cur_major}.${cur_minor}.$((cur_patch + 1))" ;;
  esac
fi

# Refuse when origin/main is already released (peeled SHA of any origin tag).
existing_on_sha=""
while read -r tsha tname kind; do
  [ -n "$tname" ] || continue
  [ "$kind" = "peeled" ] && [ "$tsha" = "$sha" ] && existing_on_sha="$existing_on_sha$tname
"
done <<EOF2
$remote_tags
EOF2
# Lightweight tags have no peeled line; their ref SHA is the commit.
for tname in $(echo "$remote_tags" | awk -v s="$sha" '$3 == "ref" && $1 == s { print $2 }'); do
  echo "$remote_tags" | grep -q " $tname peeled$" || existing_on_sha="$existing_on_sha$tname
"
done
existing_on_sha="$(echo "$existing_on_sha" | sed '/^$/d' | sort -u)"
if [ -n "$existing_on_sha" ]; then
  die "origin/main ($(git rev-parse --short "$sha")) is already tagged: $(echo "$existing_on_sha" | tr '\n' ' ')"
fi

# Refuse when the new tag already exists on origin.
if echo "$tag_names" | grep -qx "$new_tag"; then
  die "tag $new_tag already exists on origin"
fi

build_number="$(git rev-list --count "$sha")"

echo
echo "Current tag:   $current_label"
echo "New tag:       $new_tag ($magnitude bump)"
echo "Target commit: $sha"
echo "               $subject"
echo "Build number:  $build_number (git rev-list --count; what CI will use)"
echo

if [ "$dry_run" -eq 1 ]; then
  echo "Dry run: nothing created."
  exit 0
fi

if [ "$assume_yes" -ne 1 ]; then
  printf 'Create and push %s? [y/N] ' "$new_tag"
  answer=""
  read -r answer || answer=""
  case "$answer" in
    y|Y|yes|YES) ;;
    *) echo "Aborted."; exit 1 ;;
  esac
fi

git tag -a "$new_tag" -m "Release $new_tag" "$sha"

if ! git push origin "refs/tags/$new_tag"; then
  git tag -d "$new_tag" >/dev/null
  die "push of $new_tag failed; local tag removed"
fi

echo
echo "Pushed $new_tag. The iOS TestFlight workflow starts on GitHub Actions."
