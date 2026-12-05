# teamwork_310 main-side files

Files that Setup writes on the default-branch side of a project (section 3 of PROTOCOL.md), and that an accepted update rewrites. Each `##` heading is a path relative to the repository root, and the fenced block under it is the exact content of that file.

How to write them:
- Write each block byte for byte, with LF line endings.
- Fill only the places the protocol names:
  - the `project.conf` values;
  - the `ci.sh` project commands and security audit, between the `>>>` / `<<<` markers;
  - the workflow's default branch and toolchain step.
- Make the shell files executable in git: run `git update-index --chmod=+x` on everything under `.teamwork/hooks/` and on every `.teamwork/*.sh`.
- `AGENTS.md`, `CLAUDE.md` and `.gitattributes`: if the project already has one, merge these lines into it instead of replacing it.

## `.gitattributes`

````text
# teamwork_310: LF everywhere, so the shell hooks and scripts run on every OS
* text=auto eol=lf
*.bat text eol=crlf
*.cmd text eol=crlf
*.ps1 text eol=crlf

# Append-only team log (it lives on the coordination branch; kept here so a merge anywhere stays clean)
teamwork/Update.md merge=union
````

## `.github/workflows/teamwork-ci.yml`

````yaml
# teamwork_310 CI on GitHub Actions. It runs the same script as the local pre-push hook.
name: teamwork-ci

on:
  pull_request:
  push:
    branches: [main] # replaced with the default branch at setup

permissions:
  contents: read

jobs:
  teamwork-ci:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v4.2.2
      # >>> toolchain: written at setup for the project's stack, for example:
      # - uses: actions/setup-node@v4
      #   with:
      #     node-version-file: .nvmrc
      # <<< toolchain
      - run: sh .teamwork/ci.sh
````

## `.teamwork/check-coord.sh`

````sh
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
````

## `.teamwork/ci.sh`

````sh
#!/bin/sh
# teamwork_310 CI. The same script runs before every push (pre-push hook), after every pull,
# and on GitHub Actions (.github/workflows/teamwork-ci.yml). Keep it the only CI definition.
set -eu
cd "$(git rev-parse --show-toplevel)"

step() { printf '\n== %s\n' "$*"; }

step ".gitattributes"
[ -f .gitattributes ] || { echo ".gitattributes is missing" >&2; exit 1; }

step "Secrets"
bad=$(git ls-files | grep -Ei '(^|/)(\.env(\..+)?|id_rsa|id_ed25519|[^/]+\.(pem|p12|pfx|key|keystore|jks))$' \
  | grep -Ev '(^|/)\.env\.(example|sample|template)$' || true)
if [ -n "$bad" ]; then
  echo "Secret files are tracked by git:" >&2; echo "$bad" >&2; exit 1
fi
if git grep -n -I -E -f .teamwork/secret-patterns.txt -- . ':(exclude).teamwork/secret-patterns.txt' | grep -v 'teamwork-allow-secret'; then
  echo "Possible secrets above. Remove them, or add the comment 'teamwork-allow-secret' on a line that is a false positive." >&2
  exit 1
fi

step "Project checks (lint, test, build)"
# >>> project commands: written at setup, one command per line
# npm ci
# npm run lint
# npm test
# npm run build
# <<< project commands

step "Security audit"
# >>> security audit: written at setup
# npm audit --audit-level=high
# <<< security audit

printf '\nteamwork_310 CI passed.\n'
````

## `.teamwork/hooks/commit-msg`

````sh
#!/bin/sh
# teamwork_310 commit-msg hook: refuses AI attribution lines (PROTOCOL.md, rule 1).
# Installed into .git/hooks by .teamwork/install-hooks.sh.

if grep -v '^#' "$1" | grep -Eiq 'co-authored-by:.*(claude|anthropic|openai|chatgpt|gpt|copilot|codex|cursor|gemini|devin|bot@|noreply@)|generated (with|by) (an )?(ai|claude|chatgpt|copilot|codex|cursor|gemini)|noreply@anthropic\.com'; then
  echo "teamwork_310 commit-msg: refused: remove the AI attribution line (Co-Authored-By, Generated with...)." >&2
  exit 1
fi
if [ -x "$(dirname "$0")/commit-msg.local" ]; then exec "$(dirname "$0")/commit-msg.local" "$@"; fi
exit 0
````

## `.teamwork/hooks/post-merge`

````sh
#!/bin/sh
# teamwork_310 post-merge hook: after a pull, run the CI so local and pulled work are checked together.
# Informative only: git cannot undo a pull from here. Installed by .teamwork/install-hooks.sh.

if [ -f .teamwork/ci.sh ]; then
  echo "teamwork_310: new commits pulled, running .teamwork/ci.sh" >&2
  sh .teamwork/ci.sh < /dev/null >&2 || echo "teamwork_310: CI FAILED after the pull. Fix it before anything else; if the failure comes from the default branch, write a BLOCKER." >&2
fi
if [ -x "$(dirname "$0")/post-merge.local" ]; then "$(dirname "$0")/post-merge.local" "$@"; fi
exit 0
````

## `.teamwork/hooks/post-rewrite`

````sh
#!/bin/sh
# teamwork_310 post-rewrite hook: after "git pull --rebase", run the CI (same as post-merge).
# Installed by .teamwork/install-hooks.sh.

if [ "$1" = "rebase" ] && [ -f .teamwork/ci.sh ]; then
  echo "teamwork_310: rebased on new commits, running .teamwork/ci.sh" >&2
  sh .teamwork/ci.sh < /dev/null >&2 || echo "teamwork_310: CI FAILED after the rebase. Fix it before anything else; if the failure comes from the default branch, write a BLOCKER." >&2
fi
if [ -x "$(dirname "$0")/post-rewrite.local" ]; then "$(dirname "$0")/post-rewrite.local" "$@"; fi
exit 0
````

## `.teamwork/hooks/pre-push`

````sh
#!/bin/sh
# teamwork_310 pre-push hook. Installed into .git/hooks by .teamwork/install-hooks.sh.
# It enforces the team rules (teamwork/PROTOCOL.md on the coordination branch). Never bypass it.

. "$(dirname "$0")/teamwork-lib.sh"

fail() {
  echo "teamwork_310 pre-push: refused: $*" >&2
  exit 1
}

tw_load || exit 1
[ -n "$TW_ME" ] || fail "no identity. Run /teamwork_310 (or follow PROTOCOL.md section 4) first."

PATTERNS="$TW_COMMON/teamwork-secret-patterns.txt"
EMPTY_TREE=$(git hash-object -t tree /dev/null)
SETUP=0
if [ ! -s "$TW_TEAM" ]; then
  SETUP=1 # no coordination branch on origin yet: only the creator's first push of it is allowed
fi

ME_LINE=$(tw_member "$TW_ME" "$TW_TEAM")
ME_CANON=$(tw_field "$ME_LINE" 1)
ME_STATUS=$(tw_field "$ME_LINE" 6)
ME_ZONES=$(tw_field "$ME_LINE" 8)
case "$ME_STATUS" in
  kicked | kicking) fail "$TW_ME was removed from this project." ;;
esac
ADMIN=0
[ "$SETUP" = 0 ] && tw_is_admin "$TW_ME" "$TW_TEAM" && ADMIN=1

secret_scan() { # $1 base, $2 tip: refuses added lines that look like secrets
  [ -f "$PATTERNS" ] || return 0
  _hits=$(git diff "$1" "$2" | grep '^+' | grep -v '^+++' | grep -E -f "$PATTERNS" | grep -v 'teamwork-allow-secret' || true)
  [ -z "$_hits" ] || fail "possible secret in the pushed lines:
$_hits"
}

check_coord() { # $1 local sha, $2 remote sha
  _l=$1; _r=$2
  if [ "$SETUP" = 1 ]; then
    tw_zero "$_r" || fail "the team file is missing on origin/$TW_COORD. Write a BLOCKER and tell your human."
    git show "$_l:teamwork/team.conf" > "$TW_TEAM" 2>/dev/null || fail "teamwork/team.conf missing in the setup push"
    _creator=$(tw_kv creator "$TW_TEAM")
    [ "$(tw_lower "$_creator")" = "$(tw_lower "$TW_ME")" ] || fail "only the creator ($_creator) sets up $TW_COORD"
    ADMIN=1
  fi
  if tw_zero "$_r"; then _base=$EMPTY_TREE; else _base=$_r; fi

  _custom=$(tw_kv custom_files "$TW_TEAM")
  _ifs=$IFS; IFS='
'
  for _f in $(git diff --name-only "$_base" "$_l"); do
    IFS=$_ifs
    case "$_f" in
      teamwork/Update.md) ;;
      .gitattributes | teamwork/team.conf | teamwork/README.md | teamwork/PROTOCOL.md)
        [ "$ADMIN" = 1 ] || fail "$_f can only be changed by an admin. Ask with a REQUEST entry." ;;
      teamwork/*)
        if [ "$ADMIN" = 0 ]; then
          [ -n "$ME_LINE" ] && [ "$ME_STATUS" = "active" ] || fail "you can only append to teamwork/Update.md until an admin adds you"
          tw_in_zones "${_f#teamwork/}" "$_custom" || fail "$_f is not an approved custom file. Ask with a REQUEST entry."
        fi ;;
      *) fail "$_f: only teamwork/ files and .gitattributes live on $TW_COORD" ;;
    esac
  done
  IFS=$_ifs

  if ! tw_zero "$_r" && git cat-file -e "$_r:teamwork/Update.md" 2>/dev/null; then
    git cat-file -e "$_l:teamwork/Update.md" 2>/dev/null || fail "teamwork/Update.md was deleted"
    _old=$(mktemp); _new=$(mktemp)
    git show "$_r:teamwork/Update.md" > "$_old"; git show "$_l:teamwork/Update.md" > "$_new"
    tw_is_prefix "$_old" "$_new" || { rm -f "$_old" "$_new"; fail "teamwork/Update.md is append-only: an existing line was changed or removed"; }
    rm -f "$_old" "$_new"
  fi
  git show "$_l:.gitattributes" 2>/dev/null | grep -Eq '^teamwork/Update\.md[[:space:]].*merge=union' \
    || fail ".gitattributes on $TW_COORD must keep: teamwork/Update.md merge=union"
  secret_scan "$_base" "$_l"
}

check_work() { # $1 branch, $2 local sha
  _b=$1; _l=$2
  [ "$SETUP" = 0 ] || fail "set up the coordination branch first (/teamwork_310)"
  [ -n "$ME_LINE" ] || fail "$TW_ME is not in the collaborator list. Ask an admin (/teamwork_310_add)."
  [ "$ME_STATUS" = "active" ] || fail "an admin has not finished adding you yet (status: $ME_STATUS)"
  case "$(tw_lower "$_b")" in
    "$(tw_lower "$ME_CANON")"/*) ;;
    *) fail "branch '$_b' is not yours. Name your branches $ME_CANON/<type>-<slug>." ;;
  esac

  _mb=$(git merge-base "refs/remotes/origin/$TW_MAIN" "$_l" 2>/dev/null) || _mb=$EMPTY_TREE
  # Files of the method itself belong to the admins, whatever the zones say.
  _method=$(git diff --name-only "$_mb" "$_l" | while IFS= read -r _f; do
    tw_in_zones "$_f" "$TW_METHOD_FILES" && printf '  %s\n' "$_f"
  done)
  [ -z "$_method" ] || [ "$ADMIN" = 1 ] || fail "only admins change the teamwork_310 files:
$_method"

  if [ -n "$ME_ZONES" ] && [ "$ME_ZONES" != "-" ]; then
    _out=$(git diff --name-only "$_mb" "$_l" | while IFS= read -r _f; do
      tw_in_zones "$_f" "$TW_METHOD_FILES" && continue
      tw_in_zones "$_f" "$ME_ZONES" || printf '  %s\n' "$_f"
    done)
    [ -z "$_out" ] || fail "files outside your zones ($ME_ZONES):
$_out
Ask their owner with a REQUEST entry."
  fi

  if [ "$(tw_kv ci_required "$TW_TEAM")" != "0" ]; then
    [ "$(git rev-parse HEAD)" = "$_l" ] || fail "CI tests your checked-out code: check out '$_b' before pushing it"
    [ -z "$(git status --porcelain --untracked-files=no)" ] || fail "commit or stash your changes first: CI must test exactly what you push"
    [ -f .teamwork/ci.sh ] || fail ".teamwork/ci.sh is missing on this branch"
    echo "teamwork_310 pre-push: running .teamwork/ci.sh" >&2
    sh .teamwork/ci.sh < /dev/null >&2 || fail "CI failed. Fix it, or ask an admin for /teamwork_310_ci_0."
  fi
}

while read -r _lref _lsha _rref _rsha; do
  [ -n "$_lref" ] || continue
  case "$_rref" in
    refs/heads/*) _br=${_rref#refs/heads/} ;;
    refs/tags/*) [ "$ADMIN" = 1 ] || fail "only admins push tags"; continue ;;
    *) fail "unexpected ref $_rref" ;;
  esac

  if tw_zero "$_lsha"; then
    { [ "$_br" = "$TW_MAIN" ] || [ "$_br" = "$TW_COORD" ]; } && fail "deleting $_br"
    case "$(tw_lower "$_br")" in "$(tw_lower "$ME_CANON")"/*) ;; *) fail "deleting a branch that is not yours: $_br" ;; esac
    continue
  fi

  [ "$_br" = "$TW_MAIN" ] && fail "never push to $TW_MAIN. Push $ME_CANON/<type>-<slug> and open a PR."

  if ! tw_zero "$_rsha"; then
    git cat-file -e "$_rsha^{commit}" 2>/dev/null \
      || fail "origin/$_br has commits you do not have. Pull (rebase or merge) first; never force-push."
    git merge-base --is-ancestor "$_rsha" "$_lsha" || fail "force-push to $_br"
  fi

  if [ "$_br" = "$TW_COORD" ]; then
    check_coord "$_lsha" "$_rsha"
  else
    check_work "$_br" "$_lsha"
  fi
done

rm -f "$TW_TEAM"
exit 0
````

## `.teamwork/install-hooks.sh`

````sh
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
````

## `.teamwork/lib.sh`

````sh
# teamwork_310 shared shell helpers (POSIX sh). Sourced by the hooks and by check-coord.sh.
# Installed next to the hooks as .git/hooks/teamwork-lib.sh by .teamwork/install-hooks.sh.

# Files of the method itself, owned by the admins (outside every zone).
TW_METHOD_FILES=".teamwork,AGENTS.md,CLAUDE.md,.gitattributes,.github/workflows/teamwork-ci.yml"

tw_lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# tw_kv KEY FILE: value of KEY=... (first match), without CR.
tw_kv() { sed -n "s/^$1=//p" "$2" 2>/dev/null | head -n 1 | tr -d '\r'; }

# tw_zero SHA: true when SHA is all zeros (ref creation or deletion).
tw_zero() { case "$1" in *[!0]*) return 1 ;; *) return 0 ;; esac; }

# tw_field LINE N: Nth |-separated field of a member line.
tw_field() { printf '%s' "$1" | cut -d '|' -f "$2"; }

# tw_member USER TEAMFILE: prints the member line (without "member="), resolving aliases, ignoring case.
tw_member() {
  _u=$(tw_lower "$1")
  _a=$(sed -n 's/^alias=//p' "$2" | tr -d '\r' | awk -F '|' -v u="$_u" 'tolower($1)==u { print $2; exit }')
  [ -n "$_a" ] && _u=$(tw_lower "$_a")
  sed -n 's/^member=//p' "$2" | tr -d '\r' | awk -F '|' -v u="$_u" 'tolower($1)==u { print; exit }'
}

# tw_is_admin USER TEAMFILE: the creator, or an active member with admin=yes.
tw_is_admin() {
  _creator=$(tw_kv creator "$2")
  _line=$(tw_member "$1" "$2")
  [ -n "$_line" ] || return 1
  _canon=$(tw_field "$_line" 1)
  [ "$(tw_lower "$_canon")" = "$(tw_lower "$_creator")" ] && return 0
  [ "$(tw_field "$_line" 5)" = "yes" ] && [ "$(tw_field "$_line" 6)" = "active" ]
}

# tw_admins TEAMFILE: lowercase usernames of every admin, one per line (creator included).
tw_admins() {
  tw_lower "$(tw_kv creator "$1")"; echo
  sed -n 's/^member=//p' "$1" | tr -d '\r' | awk -F '|' '$5=="yes" && $6=="active" { print tolower($1) }'
}

# tw_is_prefix OLDFILE NEWFILE: true when NEWFILE starts with the exact bytes of OLDFILE.
tw_is_prefix() {
  _n=$(wc -c < "$1" | tr -d ' ')
  head -c "$_n" "$2" | cmp -s - "$1"
}

# tw_in_zones FILE ZONES: true when FILE matches one comma-separated zone pattern.
# A pattern matches the path itself and, for a folder, everything below it. "*" crosses folders.
tw_in_zones() {
  _f=$1
  _old_ifs=$IFS; IFS=,
  for _z in $2; do
    IFS=$_old_ifs
    _z=$(printf '%s' "$_z" | sed 's/^ *//; s/ *$//; s#/*$##')
    [ -n "$_z" ] || continue
    # shellcheck disable=SC2254 # the pattern must stay unquoted to glob
    case "$_f" in $_z | $_z/*) IFS=$_old_ifs; return 0 ;; esac
  done
  IFS=$_old_ifs
  return 1
}

# tw_load: reads the local settings. Sets TW_COMMON TW_COORD TW_MAIN TW_ME TW_TEAM.
tw_load() {
  TW_COMMON=$(git rev-parse --git-common-dir) || return 1
  TW_COMMON=$(cd "$TW_COMMON" && pwd)
  if [ ! -f "$TW_COMMON/teamwork-project.conf" ]; then
    echo "teamwork_310: hooks are not installed. Run: sh .teamwork/install-hooks.sh" >&2
    return 1
  fi
  TW_COORD=$(tw_kv coord_branch "$TW_COMMON/teamwork-project.conf"); TW_COORD=${TW_COORD:-teamwork}
  TW_MAIN=$(tw_kv main_branch "$TW_COMMON/teamwork-project.conf"); TW_MAIN=${TW_MAIN:-main}
  TW_ME=""
  [ -f "$TW_COMMON/teamwork-identity" ] && TW_ME=$(tr -d ' \r\n' < "$TW_COMMON/teamwork-identity")
  git fetch -q origin "+refs/heads/$TW_COORD:refs/remotes/origin/$TW_COORD" 2>/dev/null || true
  TW_TEAM=$(mktemp)
  git show "refs/remotes/origin/$TW_COORD:teamwork/team.conf" > "$TW_TEAM" 2>/dev/null || : > "$TW_TEAM"
  return 0
}
````

## `.teamwork/project.conf`

````ini
# teamwork_310 project settings, written at setup. Copied to .git/teamwork-project.conf by install-hooks.sh.
coord_branch=teamwork
main_branch=main
````

## `.teamwork/secret-patterns.txt`

````text
AKIA[0-9A-Z]{16}
gh[pousr]_[A-Za-z0-9]{36}
github_pat_[A-Za-z0-9_]{40,}
glpat-[A-Za-z0-9_-]{20,}
xox[abprs]-[A-Za-z0-9-]{10,}
sk-(ant-|proj-)?[A-Za-z0-9_-]{32,}
AIza[0-9A-Za-z_-]{35}
-----BEGIN ([A-Z]+ )?PRIVATE KEY-----
(api[_-]?key|secret|token|passwd|password)["']?[[:space:]]*[:=][[:space:]]*["'][A-Za-z0-9/+_=-]{24,}["']
````

## `AGENTS.md`

````markdown
# Agent instructions (teamwork_310)

This repository is shared by several humans, each working with one AI agent. The full rules live on the coordination branch, not here.

**Before any task:**
1. `git fetch origin`.
2. Read `git show origin/<coord>:teamwork/PROTOCOL.md` (`<coord>` is in `.teamwork/project.conf`, usually `teamwork`) and follow it. It covers setup, joining, the session routine, the log, blockers and admin commands.
3. Read `git show origin/<coord>:teamwork/team.conf` and the end of `git show origin/<coord>:teamwork/Update.md`. An open BLOCKER in your area means: stop and tell your human.

**Never:**
- add an AI co-author or mention AI in commits, PRs or files;
- push to the default branch;
- force-push or rewrite history;
- invent data or guess: when something is missing, stop and ask your human;
- bypass the git hooks (`--no-verify`).

**Commands.** When your human types or says these (any case), follow PROTOCOL.md:

| Command | Protocol section |
|---|---|
| `/teamwork_310 [request]` | section 2 |
| `/teamwork_310_gar <user>` | 8.1 |
| `/teamwork_310_rar <user>` | 8.2 |
| `/teamwork_310_kick <user>` | 8.3 |
| `/teamwork_310_add <user>` | 8.4 |
| `/teamwork_310_ci_0` | 8.5 |
| `/teamwork_310_ci_1` | 8.5 |

Write everything in English. Speak to your human in their language.
````

## `CLAUDE.md`

````markdown
# Claude Code instructions

Read and follow `AGENTS.md`. This project uses the teamwork_310 plugin: run `/teamwork_310` at the start of a session if it has not run yet.
````
