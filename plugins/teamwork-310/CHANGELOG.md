# Changelog

Each version lists what changes for a project that accepts it. The creator's agent shows these entries before the creator accepts or denies an update.

## 0.3.2 (2026-12-12)

Changes asked by the Claude plugin directory review.

- The creator's agent no longer reads the published version number on GitHub. Updates are only seen through the installed plugin.
- Agents never change repository settings:
  - branch protection is now a list of steps the creator applies in GitHub's settings;
  - during a kick, the agent only reads the collaborator's permission.

What changes for a project that accepts it: nothing in the project files.

## 0.3.1 (2026-12-05)

- Once per session, the creator's agent reads the published version number (only that) and tells the creator when an update is available from their plugin manager. It installs nothing.

What changes for a project that accepts it: nothing in the project files.

## 0.3.0 (2026-12-05)

- Agents no longer update the plugin or fetch anything to replace project files.
  - Humans update the plugin from their plugin manager.
  - The creator's agent compares the pinned version with the installed plugin, and an accepted update copies the installed files.
  - Collaborators whose plugin is older are told they can update it.
- The GitHub Actions checkout step is pinned to a commit (v4.2.2).

What changes for a project that accepts it: the workflow pins `actions/checkout`, and `project.conf` drops `plugin_repo`.

## 0.2.1 (2026-12-05)

- The development tools (self-test, template extractor) left the public repository: the directory refuses shell scripts anywhere in it. New icon.

What changes for a project that accepts it: nothing.

## 0.2.0 (2026-12-05)

Restructured to meet the Claude plugin directory rules.

- The plugin now lives in `plugins/teamwork-310/` of its repository. The self-test and the template extractor moved out of the plugin.
- The template files are no longer shipped as scripts. They are fenced blocks in `templates/main-files.md` and `templates/coord-files.md`, one heading per file path, and Setup writes them into the project. The content is unchanged.
- Skill descriptions are quoted YAML.
- The protocol no longer mentions `curl`. It uses `gh api` only.
- The plugin has an icon.

What changes for a project that accepts it: nothing in the project files. Update checks read the version from `plugins/teamwork-310/.claude-plugin/plugin.json`.

## 0.1.4 (2026-12-05)

- Public release: MIT license, requirements in the README.

What changes for a project that accepts it: nothing.

## 0.1.3 (2026-12-05)

- Setup round 2 no longer asks the creator to type names and usernames.
  - The agent lists the repository collaborators and pending invitations as options to tick.
  - It fills names and profile links from GitHub.
  - The creator only confirms a table.
  - "Other" stays for people not invited yet.
- When the agent's tool can show a form (the Claude desktop app's widget), multi-field answers are entered in a table form instead of typed lines.

What changes for a project that accepts it: only how the setup asks questions.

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
