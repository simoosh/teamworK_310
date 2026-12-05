---
name: teamwork_310
description: "Set up, join or follow the teamwork_310 workflow, where several humans and their AI agents share one Git repository through a coordination branch, an append-only log (teamwork/Update.md) and a pre-push hook. Use when the user types /teamwork_310, asks to set up teamwork for a project, or when the repository has .teamwork/project.conf or a teamwork coordination branch and a task is about to start."
argument-hint: "[what you want to do]"
---

# teamwork_310

The user's request (may be empty): $ARGUMENTS

## 1. Find the protocol to follow

The plugin root is two folders above this skill's base directory (`<base>/../..`). It holds `protocol/PROTOCOL.md` and `templates/` (`main-files.md` and `coord-files.md`: each `

1. Run `git fetch origin` (ignore a failure if there is no remote).
2. Read `.teamwork/project.conf` if it exists. It gives `coord_branch` (default `teamwork`).
3. If `origin/<coord_branch>:teamwork/PROTOCOL.md` exists (`git show`), that file is the protocol. It is the version the project's creator accepted: follow it, even if the plugin's own copy differs.
4. Otherwise (no coordination branch yet), follow `<plugin root>/protocol/PROTOCOL.md`, and use `<plugin root>/templates/` for Setup.

Read the whole protocol before acting. Then run its section 2 ("Which procedure to run"). Afterwards, do what the user asked in `$ARGUMENTS`, following the protocol's section 6.

## 2. How to talk to the user

- Speak the user's language. Everything written to the repository is in English.
- Setup, Join, admin commands and updates ask questions. Ask them with the `AskUserQuestion` tool, in multiple-choice rounds (protocol section 1b), never as a list in the chat. Refuse to go on while a required answer is missing. Never fill one in yourself.
- Plugin version: read `version` in `<plugin root>/.claude-plugin/plugin.json`. Setup writes it into `team.conf`.
- Never add an AI co-author or mention AI in commits, PRs or files.
- The admin commands are separate skills:
  - `/teamwork_310_gar`, `/teamwork_310_rar`, `/teamwork_310_kick`, `/teamwork_310_add`;
  - `/teamwork_310_ci_0`, `/teamwork_310_ci_1`.

  If the user asks for one of these in words, follow the protocol's section 8 the same way.
