#!/bin/sh
# teamwork_310: audits the coordination branch since the last check (PROTOCOL.md section 5).
# Run after "git fetch origin". Prints one line per finding:
#   HISTORY-REWRITTEN <old> <new>          origin/<coord> no longer contains the last checked commit
#   APPEND-ONLY-VIOLATION <sha> <author>   teamwork/Update.md lost or changed existing lines
#   GRANT <sha> <user>                     <user> became admin in <sha> (audit it: PROTOCOL.md 8.7)
# then "OK <n> commits checked". The agent acts on the findings; this script changes nothing but its bookmark.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"

common=$(git rev-parse --git-common-dir); common=$(cd "$common" && pwd)
conf="$here/project.conf"; [ -f "$conf" ] || conf="$common/teamwork-project.conf"
coord=$(tw_kv coord_branch "$conf"); coord=${coord:-teamwork}

new=$(git rev-parse -q --verify "refs/remotes/origin/$coord") || { echo "OK 0 commits checked (no origin/$coord)"; exit 0; }
mark="$common/teamwork-last-coord"
old=""
[ -f "$mark" ] && old=$(tr -d ' \r\n' < "$mark")

range=$new
if [ -n "$old" ]; then
  if git cat-file -e "$old^{commit}" 2>/dev/null && git merge-base --is-ancestor "$old" "$new"; then
    range="$old..$new"
  else
    echo "HISTORY-REWRITTEN $old $new"
  fi
fi

tmp_a=$(mktemp); tmp_b=$(mktemp)
n=0
for c in $(git rev-list --reverse --first-parent "$range"); do
  n=$((n + 1))
  p=$(git rev-parse -q --verify "$c^1" 2>/dev/null) || continue

  if git cat-file -e "$p:teamwork/Update.md" 2>/dev/null; then
    if git cat-file -e "$c:teamwork/Update.md" 2>/dev/null; then
      git show "$p:teamwork/Update.md" > "$tmp_a"; git show "$c:teamwork/Update.md" > "$tmp_b"
      tw_is_prefix "$tmp_a" "$tmp_b" || echo "APPEND-ONLY-VIOLATION $c $(git log -1 --format=%an "$c")"
    else
      echo "APPEND-ONLY-VIOLATION $c $(git log -1 --format=%an "$c")"
    fi
  fi

  if git cat-file -e "$c:teamwork/team.conf" 2>/dev/null; then
    git show "$c:teamwork/team.conf" > "$tmp_b"
    if git cat-file -e "$p:teamwork/team.conf" 2>/dev/null; then git show "$p:teamwork/team.conf" > "$tmp_a"; else : > "$tmp_a"; fi
    before=$(tw_admins "$tmp_a" | sort -u)
    tw_admins "$tmp_b" | sort -u | while IFS= read -r u; do
      [ -n "$u" ] || continue
      printf '%s\n' "$before" | grep -qx "$u" || echo "GRANT $c $u"
    done
  fi
done
rm -f "$tmp_a" "$tmp_b"

echo "$new" > "$mark"
echo "OK $n commits checked"
