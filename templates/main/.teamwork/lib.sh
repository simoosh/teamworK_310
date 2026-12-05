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
