#!/usr/bin/env bash
# Moves Claude Code's own files (history, credentials, settings.json, local
# config) out of this checkout's claude/ into a real ~/.claude, for machines
# where ~/.claude is still a symlink to claude/. Run it once per machine,
# before the first Home Manager switch that manages ~/.claude.
#
# Prints what it would do; pass --apply to do it. If it is interrupted, run it
# again to finish.
set -euo pipefail

apply=
case "${1:-}" in
  --apply) apply=1 ;;
  "") ;;
  *) echo "usage: $0 [--apply]" >&2; exit 2 ;;
esac

die() { echo "error: $*" >&2; exit 1; }

link=$HOME/.claude
stage=$HOME/.claude.migrating

if [[ -d $link && ! -L $link ]]; then
  [[ ! -e $stage ]] || die "both $link and $stage exist; merge them by hand"
  echo "$link is already a real directory; nothing to do."
  exit 0
fi

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
if [[ -L $link ]]; then
  actual=$(cd "$link" && pwd -P) || die "$link is a broken link"
  [[ $actual == "$repo/claude" ]] ||
    die "$link points to $actual, not $repo/claude; run the copy of this script in that checkout"
elif [[ ! -d $stage ]]; then
  echo "$link doesn't exist; nothing to do."
  exit 0
fi

processes=$(ps -u "$(id -u)" -o comm=)
if grep -qE '(^|/)\.?claude(-wrapped)?$' <<< "$processes"; then
  [[ -z $apply ]] || die "Claude Code is running; quit every session first"
  echo "note: Claude Code is running; quit every session before using --apply"
fi

# Everything under claude/ that git doesn't track, ignored files included.
list=$(mktemp)
trap 'rm -f "$list"' EXIT
git -C "$repo" ls-files -z --others --directory -- claude > "$list"

count=0
while IFS= read -r -d '' path; do
  path=${path%/}
  rel=${path#claude/}
  dest=$stage/$rel
  [[ ! -e $dest && ! -L $dest ]] || die "$dest already exists"
  echo "$path -> ~/.claude/$rel"
  if [[ -n $apply ]]; then
    mkdir -p "$(dirname "$dest")"
    mv "$repo/$path" "$dest"
  fi
  count=$((count + 1))
done < "$list"

if [[ -z $apply ]]; then
  echo "Would move $count entries. Run again with --apply to move them."
  exit 0
fi

mkdir -p "$stage"
chmod 700 "$stage"
[[ ! -L $link ]] || rm "$link"
mv "$stage" "$link"
echo "Moved $count entries. Now run the Home Manager switch."
