# teamwork_310: specification (v0.3.1)

teamwork_310 lets several humans, each working with one AI agent, share one Git repository without stepping on each other. Every change is logged and every rule is checked before a push.

It packages a method first used on a real two-person project: a `teamwork/` folder with shared rules and an append-only log, merged with Git's `union` driver so that two agents writing at once never conflict.

Plugin id: `teamwork-310` (kebab-case, required by the Claude.ai marketplace sync). Commands keep the `teamwork_310` spelling.

## 1. Goals and non-goals

**Goals (v1)**
- One command, `/teamwork_310`, sets up a project (first person), onboards a newcomer, or runs the session routine.
- A coordination branch holds the rules, the team file and the log. Agents push to it directly.
- A `pre-push` hook enforces the rules. One CI script runs the same checks locally and on GitHub Actions.
- Admin commands: give/remove admin rights, kick, add, turn the mandatory local CI off/on.
- The creator approves plugin updates. Everyone else follows the version the creator accepted.
- Works for Claude Code (plugin) and for any other agent (Codex, Cursor...) through `AGENTS.md`.

**Non-goals (v1, planned for v2)**
- Automatic role inference and the management plan (after 10 `CHANGE` entries per collaborator). v1 already labels every entry so v2 has the data.
- Automatic zone reassignment after a kick.
- GitLab. The spec is settled (GitLab username field, checked like GitHub), the implementation is not. v1 refuses non-GitHub remotes.

## 2. Universal rules

1. Never add an AI co-author. Never mention AI in commits, PRs or files.
2. Never push to `main` (or the default branch). No exception.
3. Never force-push. Never rewrite history.
4. Never invent data. Never guess. A missing resource means: stop and ask your human.
5. Before opening a PR, check that no colleague has unpushed work on the same files (section 7).
6. Security and integrity checks are mandatory before a push and after a pull (section 6).
7. CI is identical locally and on GitHub. Each collaborator picks where it runs; some cannot use GitHub Actions.
8. All documentation, log entries and commits are in English. Humans talk to their agent in any language.

## 3. Branches and files

```
main (default branch)                     teamwork (coordination branch, orphan, never merged)
├─ AGENTS.md          rules for any agent  ├─ .gitattributes        teamwork/Update.md merge=union
├─ CLAUDE.md          points to AGENTS.md  └─ teamwork/
├─ .gitattributes     LF + union line         ├─ README.md          team, admins, zones, roles (human view)
├─ .teamwork/                                 ├─ team.conf          the same, machine-readable (source of truth)
│  ├─ project.conf    coord + main names      ├─ PROTOCOL.md        procedures, pinned to the accepted version
│  ├─ ci.sh           the one CI script       ├─ Update.md          append-only log
│  ├─ check-coord.sh  audit after fetch       └─ <custom files>     e.g. Data.md, approved by the creator
│  ├─ secret-patterns.txt
│  ├─ install-hooks.sh
│  └─ hooks/          pre-push, commit-msg, post-merge, post-rewrite
└─ .github/workflows/teamwork-ci.yml  runs .teamwork/ci.sh
```

- Agents read the coordination files without switching branch: `git show origin/teamwork:teamwork/<file>`.
- Agents write to them through a worktree: `git worktree add .git/teamwork-wt teamwork`. Commit there, `git pull --rebase`, push.
- Work branches: `<username>/<type>-<slug>`, for example `simoosh/feat-login`. Nobody touches another person's branch.
- Hooks are copied into `.git/hooks/` (shared by every worktree) by `.teamwork/install-hooks.sh`. `core.hooksPath` is not used: with git 2.45.1, a local `git clone` refuses a repository that sets it.

## 4. The team file (`teamwork/team.conf`)

Line-based so that a POSIX shell hook can read it with `awk`, with no dependency.

```
plugin_version=0.1.0
platform=github
repo=owner/name
creator=simoosh
ci_required=1
labels=frontend,backend,data,docs,infra,test,security
blocker_deciders=simoosh,colleague
custom_files=Data.md
security_audit=npm audit --audit-level=high
member=<username>|<name>|<profile url>|<agent tool>|<admin yes/no>|<status>|<role>|<zones>
alias=<other account>|<member username>
```

- `status`: `active`, `kicking` (kick started, not finished), `kicked`, `readded` (re-added after a kick, the person chooses restore or new).
- `zones`: comma-separated path patterns (`src/api/*`, `docs/*`, `package.json`). `*` matches across folders. `-` means not defined yet.
- `role` and `agent tool` may be `-`. `username` may never be empty, and must exist on the platform.

## 5. Identity

- The agent of a collaborator is called `<username>'s agent`.
- The local identity lives in `.git/teamwork-identity` (one line: the username). It is never committed. The hook reads it.
- First run in a cloned project: the agent reads `gh api user` and looks the login up in `member=` and `alias=` lines.
  - Found: identity confirmed.
  - Not found: two choices, "this is another account of <member>" or "I'm a new collaborator". Either way the agent writes a `REQUEST` entry. An admin adds the `alias=` line or the `member=` line. Until then the person is read-only.
- Claude Code also stores the identity and the team list in its project memory. Other agents rely on the files only.

## 6. Checks

**`pre-push` hook (blocking)** refuses:
- any push to the default branch;
- deleting the default or coordination branch;
- a force-push (the remote tip is not an ancestor of the pushed commit);
- a work branch that does not start with `<me>/`, and in particular another member's branch;
- once my zones are defined, any changed file outside them (compared with the merge base of the default branch);
- a change to the teamwork_310 files (`.teamwork/`, `AGENTS.md`, `CLAUDE.md`, `.gitattributes`, `.github/workflows/teamwork-ci.yml`) by a non-admin. These files belong to the admins and sit outside every zone;
- any push by a kicked collaborator, an unknown identity, or a missing identity file;
- on the coordination branch:
  - a file outside `teamwork/` or `.gitattributes`;
  - an `Update.md` that is not a strict extension of the remote one;
  - a change to `team.conf`, `README.md`, `PROTOCOL.md` or `.gitattributes` by a non-admin (the creator always counts as admin);
  - a secret in the added lines;
  - a missing `merge=union` line.
- on work branches, when `ci_required=1`: a dirty tree, a HEAD different from the pushed commit, or a failing `.teamwork/ci.sh`.

**`.teamwork/ci.sh`** (same script locally and on GitHub Actions):
- `.gitattributes` present;
- no tracked secret file (`.env`, `*.pem`, `id_rsa`...) and no secret pattern in tracked files;
- the project's lint, test and build commands;
- the security audit chosen by the creator (for example `npm audit`).

**After every pull** (`post-merge`, `post-rewrite` hooks, informative): run `ci.sh` and report. Agents also run `check-coord.sh`, which reports:
- `Update.md` lines removed or changed since the last check;
- every commit that granted admin rights.

`CI_0` / `CI_1` switch `ci_required`, which only affects the local hook. GitHub Actions always runs.

## 7. Coordination

**Before any task:**
1. `git fetch origin`.
2. Read `PROTOCOL.md`, `README.md`, `team.conf` and the last ~100 lines of `Update.md` from the coordination branch.
3. Look for open blockers: a `BLOCKER` with no later `RESOLVED · re: <same title>`. If one is in my zones: stop and tell the human.

**Before a PR**, three checks for unpushed work:
1. `HEADS-UP` entries on the same paths.
2. Remote branches and open PRs touching the same files (`gh pr list --json files,headRefName`).
3. The agent asks its human to confirm with the colleagues concerned.

**Log entries**:

```
### 2026-12-05 14:20 · simoosh's agent · CHANGE · Short unique title
Labels: frontend, test
Pushed by: agent
Area: paths or topic
What: one or two lines
Impact on others: none | what the others must know or do
```

- Types: `CHANGE`, `HEADS-UP`, `QUESTION`, `REQUEST`, `BLOCKER`, `DECISION`, `RESOLVED`, `INFO`.
- `Labels` come only from `labels=` in `team.conf`.
- `Pushed by` is `agent` or `human`.

**BLOCKER**: append the entry to the coordination branch, push, stop that task, tell the human. Any person in `blocker_deciders` answers. A `RESOLVED` or `DECISION` entry with the exact title closes it.

## 8. Setup (first person = creator)

**Requires:**
- a GitHub remote;
- a default branch with at least one commit (create the repository with a README);
- `gh` logged in.

**Mandatory answers.** The agent refuses to go on until it has them:
- the creator's GitHub username (detected with `gh api user`, then confirmed);
- the number of collaborators;
- for each collaborator: name, GitHub username, which must exist (`gh api users/<name>`).
- the creator's private files (empty = none);
- who can answer a BLOCKER;
- the custom files (empty = only the base workflow);
- the labels (a subset of the master list);
- the lint, test and build commands (detected from the project, then confirmed);
- the security audit for the stack.

**Optional answers:**
- agent tool and CI mode, per collaborator;
- zones (now, or later);
- roles.

Documentation language is not asked: it is always English.

**The agent then:**
1. creates the orphan coordination branch and pushes it;
2. opens a PR from `<creator>/chore-teamwork-setup` with the main-side files;
3. installs the hooks;
4. writes the identity file and `.git/info/exclude`;
5. logs a `DECISION · Team set up` entry.

It then offers to protect the default branch: PR required, `teamwork-ci` check required. GitHub Free does not offer branch protection on private repositories.

## 9. Admin commands

Each is a separate command for autocomplete. Arguments are case-insensitive. Only admins (and the creator, always) may run them. Each one logs a `DECISION` entry.

| Command | Effect |
|---|---|
| `/teamwork_310_gar <user>` | Give admin rights |
| `/teamwork_310_rar <user>` | Remove admin rights. Refused for the last remaining admin. |
| `/teamwork_310_kick <user>` | Kick. Refused for an admin (RAR first) and for the creator. Status becomes `kicking`. The admin's agent refuses any other work until the person no longer has write access on GitHub (`gh api repos/O/R/collaborators/<u>/permission` = `read` or none) and every zone of that person is reassigned. Then status becomes `kicked`. History stays. |
| `/teamwork_310_add <user>` | Add a collaborator (username checked). Role and zones now or later. A kicked person comes back as `readded` and, on their first run, chooses: restore history, or start as new. |
| `/teamwork_310_ci_0` | Turn the mandatory local CI off for everyone |
| `/teamwork_310_ci_1` | Turn it back on |

**Admin audit.** After every fetch, `check-coord.sh` lists each admin grant. For a grant that concerns its own human, an agent asks the GitHub API who really pushed it (`gh api repos/O/R/activity`).

If the pusher was neither an admin in the parent version nor the creator, the agent:
1. demotes its own human with a new commit;
2. reverts that human's later admin changes with new commits (history is never rewritten);
3. logs a `DECISION`.

The creator is the permanent root of trust: they may always give themselves admin rights back.

## 10. Plugin updates

- `team.conf` pins `plugin_version`, and the coordination branch holds the matching `PROTOCOL.md`. The pinned protocol governs every agent, whatever plugin version is installed locally.
- Humans update the plugin only through their plugin manager. Agents never download, install or update it, and never fetch files from the internet to replace project files.
- Once per session, the creator's agent reads the published version number (only that) in `simoosh/teamworK_310`. If it is newer than the installed one, the agent tells the creator they can update from their plugin manager.
- At each session, the creator's agent compares the pinned version with the **installed** plugin version.
- If a newer version exists, it shows the installed `CHANGELOG.md` entries and offers: accept, deny, or "ask the agent whether it fits this project". The agent answers, then the creator decides.
- **Accept:**
  1. new `PROTOCOL.md` and `plugin_version` pushed to the coordination branch;
  2. a PR with the new main-side files;
  3. a `DECISION` entry.
- **Deny:** a `DECISION · Plugin vX.Y.Z denied` entry, so the same version is not offered again.
- When another collaborator's installed plugin is older than the pinned version, their agent tells them they can update it from their plugin manager. Every agent follows the pinned `PROTOCOL.md` whatever its installed version.

## 11. Known limits (v1)

- Hooks run on the pusher's machine. A human can skip them (`--no-verify`) or edit `team.conf` by hand. The admin audit and the post-pull checks catch it afterwards, they do not prevent it.
- The design puts the demotion in the hands of the usurper's own agent. A human who works without their agent is not demoted automatically. Other agents still see the illegitimate grant in `check-coord.sh` and should raise a `BLOCKER`.
- The repository activity API keeps 90 days of pushes. Older grants cannot be audited.
- The plugin repository must stay readable by every collaborator (it is public) for installs and update checks.
