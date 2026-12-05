# teamwork_310 coordination-branch files

Files that Setup writes on the coordination branch (section 3 of PROTOCOL.md). Each `##` heading is a path relative to the root of that branch, and the fenced block under it is the content of that file.

How to write them:
- Replace every `{{...}}` placeholder with the creator's answers.
- Write one `member=` line and one README table row per collaborator.
- Use LF line endings.
- Also copy `PROTOCOL.md` from this plugin to `teamwork/PROTOCOL.md`.

## `.gitattributes`

````text
* text=auto eol=lf
# Two agents appending at the same time keep both entries
teamwork/Update.md merge=union
````

## `teamwork/README.md`

````markdown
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
````

## `teamwork/Update.md`

````markdown
# Update log

Append-only. Never edit or delete an entry, yours included. Newest at the bottom. Format and types: `PROTOCOL.md` section 7.

````

## `teamwork/team.conf`

````ini
# teamwork_310 team file: the source of truth for members, admins, zones and settings.
# Only admins change it, through PROTOCOL.md section 8. teamwork/README.md is its human view.
# member=<username>|<name>|<profile url>|<agent tool>|<admin yes/no>|<status>|<role>|<zones>
#   status: active, kicking, kicked, readded. "-" means not set yet. Zones are comma-separated path patterns.
# alias=<other account>|<member username>
plugin_version={{PLUGIN_VERSION}}
platform=github
repo={{OWNER}}/{{REPO}}
creator={{CREATOR}}
ci_required=1
labels={{LABELS}}
blocker_deciders={{BLOCKER_DECIDERS}}
custom_files={{CUSTOM_FILES}}
security_audit={{SECURITY_AUDIT}}
member={{CREATOR}}|{{CREATOR_NAME}}|https://github.com/{{CREATOR}}|{{AGENT_TOOL}}|yes|active|{{ROLE}}|{{ZONES}}
````
