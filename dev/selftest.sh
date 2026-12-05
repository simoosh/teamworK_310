#!/bin/sh
# teamwork_310 self-test: builds a throw-away remote and clones, installs the hooks,
# and checks that each rule refuses or accepts what it should. Needs only git and a POSIX shell.
# Usage: sh dev/selftest.sh
set -u

DEV=$(cd "$(dirname "$0")" && pwd)
PLUGIN="$DEV/../plugins/teamwork-310"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
pass=0; failed=0

ok()   { if "$@" > "$T/out" 2>&1; then pass=$((pass + 1)); echo "  ok    $DESC"; else failed=$((failed + 1)); echo "  FAIL  $DESC (expected success)"; sed 's/^/        /' "$T/out"; fi; }
nok()  { if "$@" > "$T/out" 2>&1; then failed=$((failed + 1)); echo "  FAIL  $DESC (expected refusal)"; else pass=$((pass + 1)); echo "  ok    $DESC  -> $(grep -m1 -E "refused|FAIL|Possible|secret" "$T/out" | sed "s/^teamwork_310 [a-z-]*: //")"; fi; }

export GIT_AUTHOR_NAME=tester GIT_AUTHOR_EMAIL=tester@example.invalid GIT_COMMITTER_NAME=tester GIT_COMMITTER_EMAIL=tester@example.invalid

# --- remote with a main branch that already has the main-side files (as after the setup PR) ---
git init -q --bare -b main "$T/origin.git"
git clone -q "$T/origin.git" "$T/seed" 2> /dev/null
sh "$DEV/extract.sh" "$PLUGIN/templates/main-files.md" "$T/tpl-main"
sh "$DEV/extract.sh" "$PLUGIN/templates/coord-files.md" "$T/tpl-coord"
cp -R "$T/tpl-main/." "$T/seed/"
mkdir -p "$T/seed/src" "$T/seed/docs"
echo "app" > "$T/seed/src/app.txt"; echo "doc" > "$T/seed/docs/readme.txt"
git -C "$T/seed" add -A && git -C "$T/seed" commit -qm "chore: initial" && git -C "$T/seed" push -q origin main

clone_as() { # clone_as <dir> <identity>
  git clone -q "$T/origin.git" "$T/$1" 2> /dev/null
  (cd "$T/$1" && sh .teamwork/install-hooks.sh > /dev/null 2>&1)
  echo "$2" > "$T/$1/.git/teamwork-identity"
}
clone_as alice alice
clone_as bob bob
clone_as carol carol
clone_as dave dave
clone_as eve eve

# --- the creator sets up the coordination branch (through the hook) ---
(
  cd "$T/alice"
  git worktree add -q --detach .git/teamwork-wt 2> /dev/null
  cd .git/teamwork-wt
  git switch -q --orphan teamwork
  cp -R "$T/tpl-coord/." .
  cp "$PLUGIN/protocol/PROTOCOL.md" teamwork/PROTOCOL.md
  cat > teamwork/team.conf <<'EOF'
plugin_version=0.1.0
platform=github
repo=owner/repo
creator=alice
ci_required=1
labels=frontend,docs,test
blocker_deciders=alice
custom_files=Data.md
security_audit=none
member=alice|Alice|https://github.com/alice|claude-code|yes|active|lead|src/*
member=bob|Bob|https://github.com/bob|codex|no|active|docs|docs
member=carol|Carol|https://github.com/carol|-|no|kicked|-|-
member=dave|Dave|https://github.com/dave|-|no|active|-|-
alias=bob-work|bob
EOF
  printf '### 2026-12-05 10:00 · alice'"'"'s agent · DECISION · Team set up\n' >> teamwork/Update.md
  git add -A && git commit -qm "chore: set up teamwork coordination branch"
)
echo "Coordination branch"
DESC="creator sets up the coordination branch"; ok git -C "$T/alice/.git/teamwork-wt" push -q -u origin teamwork

coordwt() { # coordwt <dir>: worktree of the coordination branch for that clone
  git -C "$T/$1" fetch -q origin
  [ -d "$T/$1/.git/teamwork-wt" ] || git -C "$T/$1" worktree add -q "$T/$1/.git/teamwork-wt" -b teamwork origin/teamwork 2> /dev/null
  git -C "$T/$1/.git/teamwork-wt" pull -q --rebase origin teamwork 2> /dev/null
  echo "$T/$1/.git/teamwork-wt"
}

W=$(coordwt bob)
printf '\n### 2026-12-05 10:05 · bob'"'"'s agent · INFO · Hello\n' >> "$W/teamwork/Update.md"
git -C "$W" commit -qam "docs: log hello"
DESC="member appends to Update.md"; ok git -C "$W" push -q origin teamwork

sed -i 's/Team set up/Team set up (edited)/' "$W/teamwork/Update.md"; git -C "$W" commit -qam "docs: edit log"
DESC="member edits an existing Update.md line"; nok git -C "$W" push -q origin teamwork
git -C "$W" reset -q --hard HEAD~1

sed -i 's/^member=bob|Bob|https:\/\/github.com\/bob|codex|no/member=bob|Bob|https:\/\/github.com\/bob|codex|yes/' "$W/teamwork/team.conf"; git -C "$W" commit -qam "chore: grant"
DESC="non-admin gives himself admin rights"; nok git -C "$W" push -q origin teamwork
git -C "$W" reset -q --hard HEAD~1

echo "x" > "$W/teamwork/Data.md"; git -C "$W" add -A; git -C "$W" commit -qm "docs: data registry"
DESC="member edits an approved custom file"; ok git -C "$W" push -q origin teamwork

echo "x" > "$W/teamwork/Other.md"; git -C "$W" add -A; git -C "$W" commit -qm "docs: other"
DESC="member adds an unapproved coordination file"; nok git -C "$W" push -q origin teamwork
git -C "$W" reset -q --hard HEAD~1

A=$(coordwt alice)
sed -i 's/^member=bob|Bob|https:\/\/github.com\/bob|codex|no/member=bob|Bob|https:\/\/github.com\/bob|codex|yes/' "$A/teamwork/team.conf"; git -C "$A" commit -qam "chore: give admin rights to bob"
DESC="admin gives admin rights"; ok git -C "$A" push -q origin teamwork
DESC="check-coord reports the grant"; ok sh -c "cd '$T/bob' && git fetch -q origin && sh .teamwork/check-coord.sh | grep -q '^GRANT .* bob$'"

E=$(coordwt eve)
printf '\n### 2026-12-05 10:10 · eve'"'"'s agent · REQUEST · Please add me\n' >> "$E/teamwork/Update.md"; git -C "$E" commit -qam "docs: request access"
DESC="unknown collaborator appends a REQUEST"; ok git -C "$E" push -q origin teamwork

echo "Work branches"
cd "$T/bob" || exit 1
git switch -q -c bob/docs-intro
echo "more" >> docs/readme.txt; git commit -qam "docs: extend readme"
DESC="member pushes his branch inside his zones (CI runs)"; ok git push -q origin bob/docs-intro
DESC="member pushes to main"; nok git push -q origin bob/docs-intro:main
DESC="member pushes to another member's branch"; nok git push -q origin bob/docs-intro:alice/feat-x
DESC="alias account is the same member"; ok sh -c "echo bob-work > .git/teamwork-identity && git push -q origin bob/docs-intro:bob/docs-alias; r=\$?; echo bob > .git/teamwork-identity; exit \$r"

git switch -q -c bob/feat-src
echo "change" >> src/app.txt; git commit -qam "feat: touch src"
DESC="member changes a file outside his zones"; nok git push -q origin bob/feat-src

git switch -q bob/docs-intro
git commit -q --amend -m "docs: extend the readme"
DESC="force-push"; nok git push -q -f origin bob/docs-intro

git switch -q -c bob/docs-secret main
printf 'key = %s%s\n' "AKIA" "ABCDEFGHIJKLMNOP" > docs/secret.txt; git add -A; git commit -qm "docs: add notes"
DESC="CI catches a secret"; nok git push -q origin bob/docs-secret

DESC="deleting main"; nok git push -q origin :main

printf 'feat: x\n\nCo-Authored-By: Claude <noreply@anthropic.com>\n' > "$T/msg"
echo "y" >> docs/readme.txt; git add -A
DESC="commit with an AI co-author"; nok git commit -q -F "$T/msg"
git reset -q --hard

cd "$T/carol" || exit 1
git switch -q -c carol/feat-x; echo "c" > docs/c.txt; git add -A; git commit -qm "feat: c"
DESC="kicked collaborator pushes"; nok git push -q origin carol/feat-x

cd "$T/dave" || exit 1
git switch -q -c dave/feat-x; echo "d" >> src/app.txt; git commit -qam "feat: d"
DESC="member without zones pushes his own branch"; ok git push -q origin dave/feat-x
git switch -q -c dave/docs-agents main; echo "more rules" >> AGENTS.md; git commit -qam "docs: change agent rules"
DESC="non-admin changes a teamwork_310 file"; nok git push -q origin dave/docs-agents

cd "$T/alice" || exit 1
git switch -q -c alice/chore-teamwork; echo "# note" >> .teamwork/project.conf; echo "rules" >> AGENTS.md; git commit -qam "chore: update teamwork files"
DESC="admin changes teamwork_310 files outside his zones"; ok git push -q origin alice/chore-teamwork

cd "$T/eve" || exit 1
git switch -q -c eve/feat-x; echo "e" > docs/e.txt; git add -A; git commit -qm "feat: e"
DESC="unknown collaborator pushes a work branch"; nok git push -q origin eve/feat-x

echo
echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
