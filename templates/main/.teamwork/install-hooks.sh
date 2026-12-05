#!/bin/sh
# teamwork_310: installs the hooks into the repository's shared hooks folder (.git/hooks),
# used by every worktree. Safe to run again: agents run it at the start of each session.
# core.hooksPath is not used on purpose: with some git versions a local clone refuses a repository that sets it.
set -eu

top=$(git rev-parse --show-toplevel)
common=$(git rev-parse --git-common-dir)
common=$(cd "$common" && pwd)
hooks="$common/hooks"
mkdir -p "$hooks"

for h in pre-push commit-msg post-merge post-rewrite; do
  if [ -f "$hooks/$h" ] && ! grep -q 'teamwork_310' "$hooks/$h"; then
    mv "$hooks/$h" "$hooks/$h.local"   # keep an existing hook: ours runs it afterwards
    echo "teamwork_310: kept your previous $h hook as $h.local"
  fi
  cp "$top/.teamwork/hooks/$h" "$hooks/$h"
  chmod +x "$hooks/$h"
done
cp "$top/.teamwork/lib.sh" "$hooks/teamwork-lib.sh"
cp "$top/.teamwork/project.conf" "$common/teamwork-project.conf"
cp "$top/.teamwork/secret-patterns.txt" "$common/teamwork-secret-patterns.txt"

if hp=$(git config --get core.hooksPath); then
  echo "teamwork_310: warning: core.hooksPath is set to '$hp', so git ignores .git/hooks." >&2
  echo "teamwork_310: run 'git config --unset core.hooksPath' (and move those hooks to .git/hooks/<name>.local)." >&2
fi
[ -f "$common/teamwork-identity" ] || echo "teamwork_310: no identity yet: run /teamwork_310 to join the team." >&2
echo "teamwork_310: hooks installed in $hooks"
