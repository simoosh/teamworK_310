# Agent instructions (teamwork_310)

This repository is shared by several humans, each working with one AI agent. The full rules live on the coordination branch, not here.

**Before any task:**
1. `git fetch origin`.
2. Read `git show origin/<coord>:teamwork/PROTOCOL.md` (`<coord>` is in `.teamwork/project.conf`, usually `teamwork`) and follow it. It covers setup, joining, the session routine, the log, blockers and admin commands.
3. Read `git show origin/<coord>:teamwork/team.conf` and the end of `git show origin/<coord>:teamwork/Update.md`. An open BLOCKER in your area means: stop and tell your human.

**Never:**
- add an AI co-author or mention AI in commits, PRs or files;
- push to the default branch;
- force-push or rewrite history;
- invent data or guess: when something is missing, stop and ask your human;
- bypass the git hooks (`--no-verify`).

**Commands.** When your human types or says these (any case), follow PROTOCOL.md:

| Command | Protocol section |
|---|---|
| `/teamwork_310 [request]` | section 2 |
| `/teamwork_310_gar <user>` | 8.1 |
| `/teamwork_310_rar <user>` | 8.2 |
| `/teamwork_310_kick <user>` | 8.3 |
| `/teamwork_310_add <user>` | 8.4 |
| `/teamwork_310_ci_0` | 8.5 |
| `/teamwork_310_ci_1` | 8.5 |

Write everything in English. Speak to your human in their language.
