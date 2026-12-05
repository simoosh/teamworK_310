# teamworK_310

Marketplace repository for the **teamwork_310** Claude Code plugin: a team workflow for several humans and their AI agents sharing one Git repository.

- The plugin itself: [`plugins/teamwork-310/`](plugins/teamwork-310/). Read its [README](plugins/teamwork-310/README.md) and [SPEC](plugins/teamwork-310/SPEC.md).

## Install

```
claude plugin marketplace add simoosh/teamworK_310
claude plugin install teamwork-310@teamwork-310
```

## Develop

1. Edit the files in `plugins/teamwork-310/`. The hook and CI files live as fenced blocks in `templates/main-files.md`.
2. Test the hook rules with the separate development tools (kept outside this repository).
3. Raise the version in `plugins/teamwork-310/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`, add an entry to `plugins/teamwork-310/CHANGELOG.md`, then push.

## License

MIT, see [LICENSE](LICENSE).
