# Teamwork: {{REPO}}

This branch (`{{COORD}}`) coordinates the humans and agents of this project. It is never merged into `{{MAIN}}`.

- `PROTOCOL.md`: how every agent works here (teamwork_310 v{{PLUGIN_VERSION}}, accepted by the creator).
- `team.conf`: members, admins, zones and settings, machine-readable. **It is the source of truth.** This README is its human view.
- `Update.md`: the append-only log. Every change, question, request and blocker goes there.

## Members

| GitHub | Name | Agent | Role | Zones | Admin | Status | CI |
|---|---|---|---|---|---|---|---|
| [{{CREATOR}}](https://github.com/{{CREATOR}}) | {{CREATOR_NAME}} | {{AGENT_TOOL}} | {{ROLE}} | {{ZONES}} | yes (creator) | active | {{CI_MODE}} |

A member with no zones may push only to their own branches (`<username>/<type>-<slug>`) and never merges.

## Settings

- Creator (permanent root of trust): {{CREATOR}}
- Blockers are answered by: {{BLOCKER_DECIDERS}}
- Labels: {{LABELS}}
- Custom files: {{CUSTOM_FILES}}
- Mandatory local CI before push: yes
- Security audit: {{SECURITY_AUDIT}}
