# teamwork_310

A team workflow for several humans, each working with one AI agent, on one Git repository. No conflicts, no surprises, and every change logged.

- A **coordination branch** (`teamwork`) holds:
  - the team file (members, admins, zones);
  - the protocol every agent follows;
  - an **append-only log** (`Update.md`), merged with git's `union` driver so agents writing at once never conflict.
- A **pre-push hook** enforces the rules on every machine:
  - no push to `main`, no force-push;
  - your own branches only, your own zones only;
  - no secrets;
  - the log is never rewritten.
- **One CI script** (`.teamwork/ci.sh`) runs before each push, after each pull, and on GitHub Actions: the same checks everywhere.
- Works with Claude Code (this plugin) and with any agent that reads `AGENTS.md` (Codex, Cursor...).

Full design: [SPEC.md](SPEC.md). The procedures agents follow: [protocol/PROTOCOL.md](protocol/PROTOCOL.md).

## Install (Claude Code, CLI or desktop app)

```
/plugin marketplace add simoosh/teamworK_310
/plugin install teamwork-310@teamwork-310
```

Or from a terminal:

```
claude plugin marketplace add simoosh/teamworK_310
claude plugin install teamwork-310@teamwork-310
```

## Use

In a GitHub repository (with at least one commit on the default branch), type:

```
/teamwork_310
```

- **First person (the creator):** the agent asks about the team, the zones, the CI commands, then builds the coordination branch and opens a PR with the main-side files.
- **Everyone else:** clone the repository and type `/teamwork_310`. The agent finds you in the team file and shows your role and zones.
- **Every session:** the agent fetches, reads the log, checks for blockers and audits the team file before doing anything.

Admin commands (admins and the creator only):

| Command | Effect |
|---|---|
| `/teamwork_310_gar <user>` | Give admin rights |
| `/teamwork_310_rar <user>` | Remove admin rights |
| `/teamwork_310_kick <user>` | Kick a collaborator (history kept) |
| `/teamwork_310_add <user>` | Add a collaborator, re-add one, or record another account |
| `/teamwork_310_ci_0` / `/teamwork_310_ci_1` | Turn the mandatory local CI off / on |

Agents that are not Claude Code get the same procedures from `AGENTS.md`: tell them "teamwork_310 add alice" and they follow the protocol.

## Data and services

- **Personal data.** The plugin reads and stores the collaborators' GitHub usernames, names and profile links, in the project's own repository (`teamwork/team.conf`, `teamwork/README.md`).
- **Services.** It talks only to **GitHub**, through the user's own `git` and `gh`: the project's repository, and the GitHub API (usernames and profiles, collaborators, push activity, permissions, and the published plugin version number).
- **No server.** It has no server of its own, and the author receives no data.

Details: [Privacy](PRIVACY.md).

## Updates

You update the plugin yourself, from your plugin manager. The agents never download or install anything. The creator's agent only reads the published version number, and tells the creator when a newer one exists.

A project is pinned to the plugin version its creator accepted (`plugin_version` in `team.conf`). When the creator's installed plugin is newer, their agent shows the changelog and asks: accept, deny, or "is this compatible with my project?". Only the creator decides. Everyone follows the accepted protocol.

## Requirements

- A GitHub repository with at least one commit on the default branch (GitLab support is planned).
- `git` and a POSIX shell (Git Bash on Windows), and the GitHub CLI `gh`, logged in by each person.
- Each collaborator must be invited to the repository on GitHub.

## License

MIT, see [LICENSE](LICENSE).
