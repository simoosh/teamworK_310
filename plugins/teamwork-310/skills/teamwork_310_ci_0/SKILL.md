---
name: teamwork_310_ci_0
description: "teamwork_310 admin command: turn off the mandatory local CI in every collaborator's pre-push hook. GitHub Actions keeps running."
argument-hint: ""
disable-model-invocation: true
---

# teamwork_310_ci_0

Arguments (case-insensitive): $ARGUMENTS

Turn off the mandatory local CI.

1. Find the protocol exactly as the `teamwork_310` skill does: `origin/<coord_branch>:teamwork/PROTOCOL.md` (after `git fetch origin`), or this plugin's `protocol/PROTOCOL.md` (two folders above this skill's base directory) if the project has no coordination branch yet. If the project is not set up, say so and suggest `/teamwork_310`.
2. Run the Session routine (protocol section 5) if it has not run in this session.
3. Check that the user is an admin or the creator (protocol section 8). If not, refuse and say who the admins are.
4. Follow protocol section 8.5 (set ci_required=0). Ask for any missing argument; never guess it.
5. Ask every choice with the `AskUserQuestion` tool (protocol section 1b). Speak the user's language. Write commits and log entries in English, without any AI mention.
