---
name: teamwork_310_add
description: "teamwork_310 admin command: add a collaborator after setup, or re-add a kicked one, or record another account (alias) of an existing member."
argument-hint: "<github-username>"
disable-model-invocation: true
---

# teamwork_310_add

Arguments (case-insensitive): $ARGUMENTS

Add the collaborator named in the arguments.

1. Find the protocol exactly as the `teamwork_310` skill does: `origin/<coord_branch>:teamwork/PROTOCOL.md` (after `git fetch origin`), or this plugin's `protocol/PROTOCOL.md` (two folders above this skill's base directory) if the project has no coordination branch yet. If the project is not set up, say so and suggest `/teamwork_310`.
2. Run the Session routine (protocol section 5) if it has not run in this session.
3. Check that the user is an admin or the creator (protocol section 8). If not, refuse and say who the admins are.
4. Follow protocol section 8.4. Ask for any missing argument; never guess it.
5. Ask every choice with the `AskUserQuestion` tool (protocol section 1b). Speak the user's language. Write commits and log entries in English, without any AI mention.
