# teamworK_310

Marketplace repository for the **teamwork_310** Claude Code plugin: a team workflow for several humans and their AI agents sharing one Git repository.

- The plugin itself: [`plugins/teamwork-310/`](plugins/teamwork-310/). Read its [README](plugins/teamwork-310/README.md) and [SPEC](plugins/teamwork-310/SPEC.md).
- Development tools, not part of the plugin: [`dev/`](dev/)
  - `extract.sh` writes the template files out of `templates/*.md`;
  - `selftest.sh` checks every rule of the pre-push hook in a throw-away repository.

## Install

```
claude plugin marketplace add simoosh/teamworK_310
claude plugin install teamwork-310@teamwork-310
```

## Develop

1. Edit the files in `plugins/teamwork-310/`. The hook and CI scripts live as fenced blocks in `templates/main-files.md`.
2. Run the self-test from the repository root (Git Bash on Windows):
   ```
   sh dev/selftest.sh
   ```
3. Raise the version in `plugins/teamwork-310/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`, add an entry to `plugins/teamwork-310/CHANGELOG.md`, then push.

## License

MIT, see [LICENSE](LICENSE).
