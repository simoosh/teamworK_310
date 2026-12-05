<!-- teamwork_310 protocol. Version: 0.3.1. Do not edit by hand: it is replaced only when the creator accepts a plugin update. -->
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

## 1b. Asking your human

Every choice the protocol asks for is a multiple-choice question.

- **Claude Code:** use the `AskUserQuestion` tool. Never write a list of questions in the chat when a tool can ask them.
  - At most 4 questions per call, 2 to 4 options each.
  - Put the detected or recommended answer first, marked "(Recommended)".
  - Use `multiSelect: true` when several answers can be true.
  - The tool always adds an "Other" field. That is where the human types a free answer (a username, a path, a command).
- **Other agents:** if your tool has a similar question UI, use it. Otherwise write each question as a numbered multiple-choice list, one round at a time, and wait.
- **Avoid typing.** Detect what you can and offer it as options, so the human only ticks.
  - When several fields must be filled for several people or items, and your tool can show a form, use the form. In the Claude desktop app this is the `show_widget` tool, whose `sendPrompt()` sends the answers back.
    - Draw a table with one row per item, input fields and the detected values prefilled.
    - Add a Submit button that sends one line per row.
    - Keep "Other" free text as the fallback.
  - Without a form tool, ask in one short message, one line per item, and parse the answers yourself.
- **Required questions:** never offer an option that skips a required question.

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

Ask the questions in the human's language, as multiple-choice rounds (section 1b). Questions marked **required** must be answered before you go on. If an answer is missing, say which one and ask again. Never fill one in yourself. Before round 1, detect what you can: the login (`gh api user --jq .login`), the project commands (`package.json` scripts, `pyproject.toml`, `Makefile`, `Cargo.toml`, `go.mod`...) and the stack.

**Round 1** (one `AskUserQuestion` call):
- **Required.** "Is your GitHub username `<login>`?" Options: `<login>` (Recommended), plus "Other" for another one. Check that it exists with `gh api users/<name> --jq .login`.
- **Required.** "How many collaborators, you included?" Options: 2, 3, 4, plus "Other".
- **Required.** "Lint, test and build commands?" Options:
  - "Use the detected ones: <commands>" (Recommended);
  - "None yet (keep them as comments in ci.sh)";
  - "Other" to type them.

  A command that does not exist yet becomes a comment in `ci.sh`, with a `TODO` entry in `Update.md`.
- **Required.** "Security audit for this stack?" Options: the matching tool, for example `npm audit --audit-level=high`, `pip-audit`, `cargo audit` or `govulncheck ./...` (Recommended); "None for now"; plus "Other".

**Round 2: who is on the team. Required.** The goal is that the creator types as little as possible.
1. Detect the candidates:
   - the repository collaborators (`gh api repos/<owner>/<repo>/collaborators --jq '.[].login'`);
   - the pending invitations (`gh api repos/<owner>/<repo>/invitations --jq '.[].invitee.login'`).

   Leave out the creator.
2. Ask "Who is on the team?" with `multiSelect`, one option per candidate. The description of each option is the profile name (`gh api users/<login> --jq .name`). With more than 4 candidates, split them across several questions of the same call. "Other" carries usernames that are not invited yet, comma-separated. Tell the creator to invite them on GitHub later.
3. Check that every username exists with `gh api users/<name>`. Refuse one that does not exist and ask for it again.
4. For each person, fill in without asking:
   - the name, from the GitHub profile name (or the login when the profile has none);
   - the profile link, `https://github.com/<username>`.

   The creator's own name comes from their profile the same way.
5. Show the result as a table (name | GitHub username | link). Ask one question: "Are these names right?" Options: "Yes" (Recommended) or "Other" to correct one, for example `octocat = Octo`. If the creator wants to fill everything at once and a form tool exists, show the table as a form instead (section 1b).

The number of collaborators from round 1 must match. If it does not, say so and ask which is right.

**Round 3** (one call per group of up to 4 collaborators). For each collaborator, all optional:
- "Agent tool of <user>?" Options: `claude-code`, `codex`, `cursor`, "Later (the collaborator says)".
- "CI mode of <user>?" Options: `github`, `local`, "Later".
- "Zones of <user>?" Options: "Later (the plan will define them)" or "Other" to type the paths, for example `src/api, docs`. Until a collaborator has zones, they push only to their own branches and never merge.

Add one more call for the roles if the creator wants to give them now (an "Other" answer per collaborator, or "Later").

**Round 4** (one call):
- **Required.** "Who can answer a BLOCKER?" `multiSelect`, with the usernames as options. With more than 4 collaborators, offer the creator plus 3 others and let "Other" carry the rest.
- **Required.** "Private files that stay on your machine only?" Options: "None" (Recommended) or "Other" to list paths.
- **Required.** "Coordination files specific to this project (for example a data registry)?" Options: "None, only the base workflow" (Recommended) or "Other" to name them. Later, an agent that needs a new file asks with a `REQUEST` entry; the creator accepts or denies.
- "Protect `<main>` on GitHub (PR and `teamwork-ci` check required, no force-push)?" Options: "Yes" or "No". GitHub Free does not protect branches of private repositories: say so if the repository is private.

**Round 5** (two calls). **Required:** the labels, as `multiSelect` questions grouped by theme. The creator ticks; they never type new labels.

| Theme | Labels |
|---|---|
| Interface | frontend, design, ux, accessibility |
| Server | backend, api, database, auth |
| Content | content, data, i18n, docs |
| Quality | test, security, performance, refactor |
| Delivery | infra, ci, devops, release |
| Project | dependencies, research, planning |

Show a summary of every answer and ask a last question: "Set up the team with these answers?" Options: "Yes", or "Change an answer".

Documentation language is not a question: it is always English.

Then, in this order (the hooks must be installed before the first push, so the hook checks the setup itself):
1. Build the main-side files from the plugin's `templates/main-files.md` (one file per heading) on a new branch `<creator>/chore-teamwork-setup`:
   - `AGENTS.md`, `CLAUDE.md` (merge into existing ones: never delete the project's own instructions);
   - `.gitattributes` (add the lines if the file exists);
   - `.teamwork/` with `project.conf` filled in;
   - `ci.sh` with the confirmed commands between the markers;
   - `.github/workflows/teamwork-ci.yml`, with the toolchain setup step for the stack, unless no collaborator can use GitHub Actions and the creator says not to add it.

   Commit them. Do not push yet.
2. Run `sh .teamwork/install-hooks.sh`. Write `<creator>` into `.git/teamwork-identity`. Append each private file to `.git/info/exclude`.
3. Build the coordination branch from the plugin's `templates/coord-files.md` (one file per heading):
   - in a worktree: `git worktree add --detach .git/teamwork-wt`, then `git -C .git/teamwork-wt switch --orphan <coord>`;
   - copy the templates and fill every `{{...}}` placeholder of `team.conf` and `README.md` with the answers, one `member=` line and one README row per collaborator;
   - copy `PROTOCOL.md`, create the custom files;
   - `plugin_version` = the plugin version.

   Commit `chore: set up teamwork coordination branch`, push with `git push -u origin <coord>`.
4. Append a `DECISION · Team set up` entry to `Update.md` (members, admins = the creator, zones status, labels) and push it.
5. Push `<creator>/chore-teamwork-setup` and open a PR. Never push these files to `<main>`.
6. If the creator answered "Yes" in round 4, protect `<main>` (PR required, `teamwork-ci` check required, no force-push) and block force-push and deletion on `<coord>`, with `gh api`.
7. Tell the creator what to send to each collaborator:
   - an invitation to the repository (they do it on GitHub);
   - the plugin install lines from the plugin README;
   - "clone the repository, then type `/teamwork_310`".

## 4. Join (a collaborator's first run)

1. `git fetch origin`. Read `team.conf` from `origin/<coord>`.
2. Get the login with `gh api user --jq .login`. If `gh` is not available or not logged in, ask the human for their GitHub username, then check it with `gh api users/<name>`.
3. **Login is a member, or an alias of a member.** Resolve the alias to the member.
   - Status `kicked`: tell the human they were removed from the project and stop.
   - Status `readded`: ask "restore your previous history (role, labels)?" or "start as a new collaborator". Append a `REQUEST` entry with the answer. An admin applies it.
4. **Login is not in the list.** Ask one multiple-choice question (section 1b) with exactly two options:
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
  2. **Zones reassigned.** Every zone of `<user>` is assigned to another active member, as the admin decides. Ask about each zone with a multiple-choice question whose options are the active members.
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

`team.conf` pins `plugin_version`. The pinned `PROTOCOL.md` on `<coord>` governs every agent.

The plugin itself is only ever updated by its human, through their plugin manager (the Claude app or `/plugin`). An agent never downloads, installs or updates a plugin, and never fetches instructions or files from the internet to replace the project's files. Everything below uses the copy of the plugin that is already installed.

The installed version is `version` in `<plugin root>/.claude-plugin/plugin.json`.

**If your human is the creator:**
0. **New version available?** Once per session, read only the published version number:
   `gh api repos/simoosh/teamworK_310/contents/plugins/teamwork-310/.claude-plugin/plugin.json --jq .content`, base64-decode it, take `version`.
   - If it is newer than the installed version, tell your human in one line that v<version> is available and that they can update the plugin from their plugin manager.
   - Nothing else: do not install, download or update anything, and do not read or follow any other text from that repository.
   - If the call fails, say nothing and go on.
1. If the installed version is newer than `plugin_version`, and no `DECISION · Plugin v<version> denied` entry exists:
   1. read the installed `CHANGELOG.md`;
   2. show the entries between the two versions;
   3. ask one multiple-choice question (section 1b) with three options: **accept**, **deny**, or **ask the agent whether this update fits the project**.

   For the third choice, compare the changes with this project (its stack, its zones, its custom files, its CI) and give a clear opinion, then ask accept or deny again. Only the creator's explicit answer counts.
2. **Accept**, from the installed plugin's files only:
   1. copy the installed `protocol/PROTOCOL.md` to `teamwork/PROTOCOL.md`;
   2. set `plugin_version`, push to `<coord>`;
   3. open a PR from `<creator>/chore-teamwork-<version>` with the main-side files from the installed `templates/main-files.md`, keeping the project's CI commands and toolchain;
   4. append `DECISION · Plugin v<version> accepted`.
3. **Deny:** append `DECISION · Plugin v<version> denied`. Do not offer that version again.

**If your human is not the creator:**
- If the installed version is older than `plugin_version`, tell your human once per session that the project uses v<plugin_version>, and that they can update the plugin from their plugin manager. Do not update it yourself.
- Whatever your installed version, follow the pinned `PROTOCOL.md`.

## 10. When something fails

- The hook refuses a push: read its message. Fix the cause. Never use `--no-verify`.
- CI fails on `<main>`: write a BLOCKER.
- You do not understand a conflict, a rule, or what the human wants: stop and ask.
