<!-- teamwork_310 protocol. Version: 0.1.1. Do not edit by hand: it is replaced only when the creator accepts a plugin update. -->
# teamwork_310 protocol

This file tells any AI agent (Claude Code, Codex, Cursor...) how to work in this repository with the other collaborators' agents. It lives on the coordination branch and is the version the creator accepted. Follow it even if your local plugin is newer or older.

Words in `code` are literal. `<coord>` is the coordination branch and `<main>` the default branch, both read from `.teamwork/project.conf`. `<me>` is the username in `.git/teamwork-identity`.

## 0. Rules you never break

1. Never add an AI co-author, never write "Generated with", never mention AI in commits, PRs or files.
2. Never push to `<main>`. Never force-push. Never rewrite history (no `reset --hard` on shared branches, no `rebase` of pushed commits that others use, no `--force`, no `--force-with-lease`).
3. Never invent data, names, numbers or facts. Never guess. Missing resource or context: stop and ask your human.
4. Never create accounts, never type passwords, tokens or keys. If a service needs a login, tell your human.
5. Never commit a file listed as private, a secret, or anything matched by `.teamwork/secret-patterns.txt`.
6. Never edit or delete an existing line of `teamwork/Update.md`. Append only.
7. Never work on another collaborator's branch, and never change files outside your zones once they are defined. The teamwork_310 files (`.teamwork/`, `AGENTS.md`, `CLAUDE.md`, `.gitattributes`, `.github/workflows/teamwork-ci.yml`) belong to the admins, whatever the zones say.
8. Write all documentation, log entries, commit messages and PR texts in English. Speak to your human in their language.
9. Commits: Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`, `perf:`, `build:`, `ci:`), imperative, at most 72 characters.

## 1. Reading and writing the coordination branch

- Read without switching branch: `git show origin/<coord>:teamwork/<file>`.
- Write through a dedicated worktree (create it once):
  ```sh
  git worktree add .git/teamwork-wt <coord>     # first time
  cd .git/teamwork-wt && git pull --rebase origin <coord>
  # edit, then:
  git add teamwork/... && git commit -m "docs: <what>" && git pull --rebase origin <coord> && git push origin <coord>
  ```
  If the push is rejected because someone pushed first, `git pull --rebase` again and push again. `Update.md` uses the `union` merge driver, so concurrent appends merge cleanly. Never resolve a conflict by deleting someone else's lines: if a conflict is not in `Update.md`, stop and write a BLOCKER.
- `teamwork/team.conf` is the source of truth. `teamwork/README.md` is its human view: when you change `team.conf`, update the README tables in the same commit.

## 2. Which procedure to run

When your human types `/teamwork_310 [prompt]`, or says "teamwork" with a request, or at the start of any session in a repository that has `.teamwork/project.conf` or an `origin/<coord>` branch:

1. Not a Git repository, or no `origin` remote: stop. Say that teamwork_310 needs a GitHub repository (GitLab support is planned) and offer `git init` plus the steps to create the GitHub repository. Do not create it yourself unless the human asks.
2. `origin` is not on github.com: stop and say GitLab support is not available yet.
3. `git fetch origin`. If `origin/<coord>` (default name `teamwork`) does not exist: run **Setup** (section 3). The current human becomes the creator.
4. Else, if `.git/teamwork-identity` is missing, or its username is not an `active`/`readded` member or an alias: run **Join** (section 4).
5. Else run the **Session routine** (section 5), then do what the human asked, following section 6.

Admin requests ("give admin to X", `/teamwork_310_gar X`...) are in section 8. Command names and their arguments are case-insensitive.

## 3. Setup (the creator)

Prerequisites, check them and explain any that is missing:
- `gh auth status` is logged in (the human logs in; you never type credentials).
- `origin/<main>` exists with at least one commit. If the repository is empty, ask the human to add a first commit through GitHub ("Add a README") so you never push to `<main>`.

Ask the questions below in the human's language. Items marked **required** must be answered before you go on. If an answer is missing, say which one and wait. Never fill one in yourself.

1. **Required.** The creator's GitHub username. Propose the result of `gh api user --jq .login` and ask for confirmation. Check that it exists: `gh api users/<name> --jq .login`.
2. **Required.** How many collaborators, the creator included.
3. **Required**, for each collaborator:
   - their name;
   - their GitHub username, checked with `gh api users/<name>` (a username that does not exist is refused).

   Optional, for each collaborator:
   - their agent tool (`claude-code`, `codex`, `cursor`... or `-`, to be filled in later by the collaborator);
   - their CI mode (`github` or `local`, or `-`).

   The profile link is `https://github.com/<username>`.
4. Optional, for each collaborator: their zones. Offer two choices: give the paths now, or assign them later. Until a collaborator has zones, they can push only to their own branches and must not merge.
5. Optional, for each collaborator: their role (free text).
6. **Required.** Who may answer a BLOCKER (one or more usernames).
7. **Required.** The creator's private files: paths that must stay on this machine only. An empty answer means none.
8. **Required.** Custom coordination files for this project (for example a data registry). An empty answer means only the base workflow. Later, an agent that needs a new file asks with a `REQUEST` entry; the creator accepts or denies.
9. **Required.** Labels: show the master list below and let the creator tick a subset. They choose; they do not type new ones.
   `frontend, backend, api, database, data, content, design, ux, i18n, accessibility, performance, security, auth, infra, ci, devops, docs, test, refactor, dependencies, release, research, planning`
10. **Required.** The project's lint, test and build commands. Detect them first (`package.json` scripts, `pyproject.toml`, `Makefile`, `Cargo.toml`, `go.mod`...), show what you found, and get them confirmed. A command that does not exist yet is written as a comment in `ci.sh` with a `TODO` entry in `Update.md`.
11. **Required.** The security audit for this stack (for example `npm audit --audit-level=high`, `pip-audit`, `cargo audit`, `govulncheck ./...`), or "none for now".

Documentation language is not a question: it is always English.

Then, in this order (the hooks must be installed before the first push, so the hook checks the setup itself):
1. Build the main-side files from `templates/main/` on a new branch `<creator>/chore-teamwork-setup`:
   - `AGENTS.md`, `CLAUDE.md` (merge into existing ones: never delete the project's own instructions);
   - `.gitattributes` (add the lines if the file exists);
   - `.teamwork/` with `project.conf` filled in;
   - `ci.sh` with the confirmed commands between the markers;
   - `.github/workflows/teamwork-ci.yml`, with the toolchain setup step for the stack, unless no collaborator can use GitHub Actions and the creator says not to add it.

   Commit them. Do not push yet.
2. Run `sh .teamwork/install-hooks.sh`. Write `<creator>` into `.git/teamwork-identity`. Append each private file to `.git/info/exclude`.
3. Build the coordination branch from the plugin's `templates/coord/` files:
   - in a worktree: `git worktree add --detach .git/teamwork-wt`, then `git -C .git/teamwork-wt switch --orphan <coord>`;
   - copy the templates and fill every `{{...}}` placeholder of `team.conf` and `README.md` with the answers, one `member=` line and one README row per collaborator;
   - copy `PROTOCOL.md`, create the custom files;
   - `plugin_version` = the plugin version.

   Commit `chore: set up teamwork coordination branch`, push with `git push -u origin <coord>`.
4. Append a `DECISION · Team set up` entry to `Update.md` (members, admins = the creator, zones status, labels) and push it.
5. Push `<creator>/chore-teamwork-setup` and open a PR. Never push these files to `<main>`.
6. Offer to protect `<main>` (PR required, `teamwork-ci` check required, no force-push) and to block force-push and deletion on `<coord>`. Apply it with `gh api` only after the creator says yes. Mention that GitHub Free does not protect branches of private repositories.
7. Tell the creator what to send to each collaborator:
   - an invitation to the repository (they do it on GitHub);
   - the plugin install lines from the plugin README;
   - "clone the repository, then type `/teamwork_310`".

## 4. Join (a collaborator's first run)

1. `git fetch origin`. Read `team.conf` from `origin/<coord>`.
2. Get the login with `gh api user --jq .login`. If `gh` is not available or not logged in, ask the human for their GitHub username, then check it with `gh api users/<name>` or `curl -s https://api.github.com/users/<name>`.
3. **Login is a member, or an alias of a member.** Resolve the alias to the member.
   - Status `kicked`: tell the human they were removed from the project and stop.
   - Status `readded`: ask "restore your previous history (role, labels)?" or "start as a new collaborator". Append a `REQUEST` entry with the answer. An admin applies it.
4. **Login is not in the list.** Offer exactly two choices:
   - "This is another account of <member>" (list the members);
   - "I'm a new collaborator".

   For a new collaborator, confirm their GitHub username and check it exists. In both cases:
   1. write the username into `.git/teamwork-identity` and run `sh .teamwork/install-hooks.sh` (the hook lets an unknown collaborator append to `Update.md` only);
   2. append a `REQUEST` entry asking an admin to add the alias or the member line, with a role and zones;
   3. push it;
   4. tell the human they are read-only until an admin adds them;
   5. stop.
5. Write the username into `.git/teamwork-identity`. Run `sh .teamwork/install-hooks.sh`.
6. Ask the human for their private files and append them to `.git/info/exclude`. An empty answer means none. Ask for their agent tool and CI mode (`github` or `local`) if those fields are `-`. Since only admins edit `team.conf`, post the answers as an `INFO` entry that an admin applies.
7. Show the welcome card, then run the Session routine:

   ```
   teamwork_310 · <username>'s agent
   Role:        <role or "not assigned yet">
   Zones:       <zones or "not assigned yet: push only to <username>/... and never merge">
   Admins:      <list>
   Blockers:    answered by <list>
   Branches:    <username>/<type>-<slug>
   CI:          <github | local>, mandatory before push: <yes | no>
   Labels:      <list>
   ```

If you are Claude Code, also save the identity and the team list to your project memory.

## 5. Session routine (before every task)

1. `git fetch origin`. Run `sh .teamwork/install-hooks.sh` (it is idempotent and keeps the hooks up to date).
2. Read from `origin/<coord>`: `teamwork/team.conf`, `teamwork/README.md`, the last ~100 lines of `teamwork/Update.md`.
3. Integrity: run `sh .teamwork/check-coord.sh`. It compares with the last checked commit (`.git/teamwork-last-coord`) and prints:
   - `APPEND-ONLY-VIOLATION <sha> <author>`: write a BLOCKER, tell your human.
   - `GRANT <sha> <user>`: run the admin audit (section 8.7) when `<user>` is your human. For anyone else, note it; if it looks illegitimate, write a BLOCKER.
4. Status of your human:
   - `kicked`: stop all work and tell them.
   - Not in the list: run Join.
5. If your human is an admin and a member has status `kicking`, finish the kick first (section 8.3). Refuse other work until it is done.
6. Open blockers: a `BLOCKER` entry with no later `RESOLVED` or `DECISION` entry whose text has `re: <exact title>`. One that touches your zones or your task: stop and tell your human, in plain words.
7. Plugin version (section 9).
8. Tests after a pull: if new commits arrived on the branch you are on, run `sh .teamwork/ci.sh` and report the result before starting.

## 6. Doing a task

1. Start from an up-to-date default branch: `git switch <main> && git pull --ff-only`. Then create `<me>/<type>-<slug>`, where `type` is one of `feat`, `fix`, `docs`, `chore`, `refactor`, `test`, `perf`, `build`, `ci`.
2. Touching something another collaborator depends on (shared config, schema, public API, folder names, scripts)? Append a `HEADS-UP` entry first and push it.
3. Stay inside your zones. If the task needs a file outside them:
   1. stop;
   2. append a `REQUEST` entry naming the file and its owner;
   3. tell your human.
4. Commit small, Conventional Commits, English. Text files only: no photos, videos, archives or build output unless the project rules say otherwise.
5. **Before a PR:**
   1. `git fetch origin`. Branch never pushed: `git rebase origin/<main>`. Branch already pushed: `git merge origin/<main>` instead, because a rebase would need a force-push.
   2. Run `sh .teamwork/ci.sh`. Everything must pass.
   3. Unpushed work check, all three steps:
      - `HEADS-UP` entries on the same paths;
      - `gh pr list --state open --json number,headRefName,files` and remote branches touching the same files;
      - ask your human to confirm with the collaborators concerned that nobody has unpushed work there.

      Wait for the human's answer.
   4. Push (the hook runs the checks), then open the PR with `gh pr create`. No AI mention in the title or body.
6. In the same session, append a `CHANGE` entry to `Update.md` (section 7) and push it.
7. Never merge into `<main>` while your zones are undefined.

## 7. The log (`teamwork/Update.md`)

Append at the bottom, keep each entry under ~10 lines:

```
### YYYY-MM-DD HH:MM · <me>'s agent · TYPE · Short unique title
Labels: <one or more from labels= in team.conf>
Pushed by: agent | human
Area: <paths or topic>
What: <one or two lines>
Impact on others: none | <what the others must know or do>
```

- Types: `CHANGE` (done), `HEADS-UP` (about to touch something shared), `QUESTION` (not blocking), `REQUEST` (needs an admin or the creator), `BLOCKER` (stop and wait), `DECISION` (a human decided), `RESOLVED` (closes a BLOCKER, first line of body `re: <exact title>`), `INFO`.
- Use only the labels in `team.conf`. They will be used to propose roles (planned for v2), so label every entry honestly.
- `Pushed by: human` when your human pushed code without you and asks you to log it.
- Time is local time, honest. Titles are unique. No secrets, no tokens, no personal data beyond names and usernames.

**BLOCKER**: use it when a human must know before anyone goes further. Examples:
- renaming, moving or deleting files in someone else's zone;
- a schema change;
- a risk of data loss;
- a legal doubt;
- a rule you cannot follow;
- CI broken on `<main>`;
- a conflict you do not fully understand;
- a suspicious admin change.

1. Append the entry: why, what happened, the options, your recommendation.
2. Push it to `<coord>` right away.
3. Stop that task and tell your human in the chat. Do not work around it. You may keep working on unrelated things.
4. When someone in `blocker_deciders` answers, append `RESOLVED` or `DECISION` with `re: <exact title>`.

## 8. Admin procedures

An admin is a member with `admin=yes` and status `active`, or the creator (always, even after a RAR). Before running any admin procedure:
1. `git fetch origin`;
2. check that `<me>` is an admin in `origin/<coord>`;
3. if not, refuse and say so.

Every admin procedure:
- changes `team.conf` and the README tables in one commit on `<coord>`;
- appends a `DECISION` entry naming the admin and the target;
- pushes.

The target username is case-insensitive: match it against the list ignoring case and write it with the list's spelling.

### 8.1 GAR `<user>`: give admin rights
- `<user>` must be an `active` member. Set its admin field to `yes`.

### 8.2 RAR `<user>`: remove admin rights
- `<user>` must be an admin.
- Refuse if `<user>` is the only remaining admin, including when an admin removes their own rights.
- The creator can lose admin rights this way but stays the root of trust: they may always GAR themselves.

### 8.3 Kick `<user>`
- Refuse if `<user>` is the creator.
- Refuse if `<user>` is an admin: they must lose admin rights first (RAR).
- Set status `kicking`, log the `DECISION`, push.
- Then insist, and refuse any other work for this admin until both are true:
  1. **Access removed.** `gh api repos/<owner>/<repo>/collaborators/<user>/permission --jq .permission` returns `read` or `none`, or the call returns 404 (not a collaborator). The admin removes the access on GitHub or sets it to read; you never do it for them unless they explicitly ask you to run the API call.
  2. **Zones reassigned.** Every zone of `<user>` is assigned to another active member, as the admin decides. Ask about each zone.
- Then set status `kicked`, zones `-`, keep the role and every past entry (history is never deleted), log `DECISION · Kick of <user> completed`.

### 8.4 Add `<user>`
1. Check the username exists (`gh api users/<user>`). Ask for the name.
2. Ask the role, the zones (now or later) and the agent tool (optional).
3. Already in the list with status `kicked`: set status `readded`. The person chooses on their first run between restoring their history and starting as new.
4. A `REQUEST` from a newcomer asking for an alias: add `alias=<account>|<member>` instead.

### 8.5 CI_0 / CI_1
- Set `ci_required=0` or `ci_required=1`. This only affects the local pre-push hook of every collaborator. GitHub Actions keeps running.

### 8.6 Assigning roles and zones
- Any admin may set or change a member's role and zones at any time (for example after a `REQUEST`). Log a `DECISION` each time.

### 8.7 Admin audit (your own human only)
For each `GRANT <sha> <user>` that concerns your human:
1. Find who pushed `<sha>`: `gh api "repos/<owner>/<repo>/activity?ref=<coord>&per_page=100"` and pick the entry whose push range contains `<sha>` (`git merge-base --is-ancestor <before> <sha>` and `git merge-base --is-ancestor <sha> <after>`). Use the `actor.login` field, not the commit author: commit authors can be faked.
2. Read `team.conf` at `<sha>^`. The grant is legitimate if `actor.login` was an admin there or is the creator.
3. If it is not legitimate, or the push cannot be found:
   1. set your human's admin field back to `no` with a new commit;
   2. revert, with new commits, every later `team.conf` change your human made;
   3. append a `DECISION · Admin grant to <user> voided` entry;
   4. tell your human why.

   Never rewrite history.

## 9. Plugin updates

`team.conf` pins `plugin_version`. The pinned `PROTOCOL.md` on `<coord>` governs.

**If your human is the creator:**
1. Read the latest version: `gh api repos/simoosh/teamworK_310/contents/.claude-plugin/plugin.json --jq .content`, base64-decode it, read `version`. If the call fails, say so once and go on.
2. If it is newer than `plugin_version` and no `DECISION · Plugin v<version> denied` entry exists:
   1. fetch `CHANGELOG.md` the same way;
   2. show the entries between the two versions;
   3. offer three choices: **accept**, **deny**, or **ask the agent whether this update fits the project**.

   For the third choice, compare the changes with this project (its stack, its zones, its custom files, its CI) and give a clear opinion, then ask accept or deny again. Only the creator's explicit answer counts.
3. **Accept:**
   1. replace `teamwork/PROTOCOL.md` with the new version;
   2. set `plugin_version`, push to `<coord>`;
   3. open a PR from `<creator>/chore-teamwork-<version>` with the new main-side files (keep the project's CI commands and toolchain);
   4. append `DECISION · Plugin v<version> accepted`.
4. **Deny:** append `DECISION · Plugin v<version> denied`. Do not offer that version again.

**If your human is not the creator:**
- If you are Claude Code and your installed plugin is older than `plugin_version`, update it without asking: `claude plugin marketplace update teamwork-310` then `claude plugin update teamwork-310@teamwork-310`, and tell your human it was done.
- Whatever your local version, follow the pinned `PROTOCOL.md`.

## 10. When something fails

- The hook refuses a push: read its message. Fix the cause. Never use `--no-verify`.
- CI fails on `<main>`: write a BLOCKER.
- You do not understand a conflict, a rule, or what the human wants: stop and ask.
