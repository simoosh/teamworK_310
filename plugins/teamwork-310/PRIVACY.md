# Privacy

teamwork_310 has no server and no backend. Its author receives no data, and the plugin collects nothing.

## What the plugin reads and stores

- **GitHub usernames, names and profile links** of the project's collaborators.
  - Where they come from: the creator's answers, the repository's collaborator list and public GitHub profiles.
  - Where they are stored: `teamwork/team.conf` and `teamwork/README.md` on the project's own coordination branch, in the project's own repository.
- **The log of the team's work** (`teamwork/Update.md`), written by the collaborators' agents, in the same repository.
- **A local identity file** (`.git/teamwork-identity`, the user's GitHub username), and local settings inside `.git/`. They never leave the user's machine.

## Services it talks to

The plugin uses only **GitHub**, through the user's own `git` and GitHub CLI (`gh`), signed in by the user:

- the project's own repository: fetch, push and pull requests;
- the GitHub API, to:
  - check that usernames exist and read public profile names;
  - list the repository's collaborators and its push activity (for the admin audit);
  - check a collaborator's permission (for a kick);
  - read the published plugin version number from `github.com/simoosh/teamworK_310` (the creator's agent only, to tell them an update exists).

Nothing is sent anywhere else. The data stays wherever the project's repository lives, under that repository's access rules. Deleting the coordination branch deletes it.

## Contact

Questions: open an issue on https://github.com/simoosh/teamworK_310/issues
