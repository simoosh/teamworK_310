# Changelog

Each version lists what changes for a project that accepts it. The creator's agent shows these entries before the creator accepts or denies an update.

## 0.1.2 (2026-12-05)

- Every question is now a multiple-choice question: in Claude Code, the agent uses the `AskUserQuestion` tool, and other agents use numbered choices.
- The setup asks its questions in 5 rounds:
  - username, number of collaborators, project commands and security audit;
  - names and usernames;
  - agent tool, CI mode and zones of each collaborator;
  - blockers, private files, custom files and branch protection;
  - labels by theme.

  It ends with a summary to confirm.
- Join, kick, readded and update choices use the same UI.

What changes for a project that accepts it: only how agents ask questions.

## 0.1.1 (2026-12-05)

Fixes found by a first real setup on a test repository.

- The teamwork_310 files (`.teamwork/`, `AGENTS.md`, `CLAUDE.md`, `.gitattributes`, `.github/workflows/teamwork-ci.yml`) now belong to the admins, outside every zone. Before, the hook refused the creator's own setup PR when those files were outside the creator's zones.
- Setup order: the hooks are installed before the first push, so the hook checks the creation of the coordination branch.
- Protocol: every `{{...}}` placeholder must be filled, with one `member=` line and one README row per collaborator.

What changes for a project that accepts it: non-admins can no longer change those files, even inside their zones.

## 0.1.0 (2026-12-05)

First version.

- `/teamwork_310`: setup (creator), join (collaborators), session routine.
- Coordination branch `teamwork` with `README.md`, `team.conf`, `PROTOCOL.md`, `Update.md` (append-only, `merge=union`).
- `pre-push` hook:
  - refuses pushes to the default branch, force-pushes, other people's branches, files outside zones, pushes by kicked or unknown collaborators;
  - refuses non-admin changes to the team file;
  - refuses changes to existing `Update.md` lines, and secrets.
- `.teamwork/ci.sh`: one CI script for the hook, after pulls, and GitHub Actions.
- Admin commands: `gar`, `rar`, `kick`, `add`, `ci_0`, `ci_1`.
- Admin audit through the GitHub repository activity API.
- Plugin updates approved by the creator only.
