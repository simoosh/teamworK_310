# Changelog

Each version lists what changes for a project that accepts it. The creator's agent shows these entries before the creator accepts or denies an update.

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
