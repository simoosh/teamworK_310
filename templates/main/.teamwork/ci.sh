#!/bin/sh
# teamwork_310 CI. The same script runs before every push (pre-push hook), after every pull,
# and on GitHub Actions (.github/workflows/teamwork-ci.yml). Keep it the only CI definition.
set -eu
cd "$(git rev-parse --show-toplevel)"

step() { printf '\n== %s\n' "$*"; }

step ".gitattributes"
[ -f .gitattributes ] || { echo ".gitattributes is missing" >&2; exit 1; }

step "Secrets"
bad=$(git ls-files | grep -Ei '(^|/)(\.env(\..+)?|id_rsa|id_ed25519|[^/]+\.(pem|p12|pfx|key|keystore|jks))$' \
  | grep -Ev '(^|/)\.env\.(example|sample|template)$' || true)
if [ -n "$bad" ]; then
  echo "Secret files are tracked by git:" >&2; echo "$bad" >&2; exit 1
fi
if git grep -n -I -E -f .teamwork/secret-patterns.txt -- . ':(exclude).teamwork/secret-patterns.txt' | grep -v 'teamwork-allow-secret'; then
  echo "Possible secrets above. Remove them, or add the comment 'teamwork-allow-secret' on a line that is a false positive." >&2
  exit 1
fi

step "Project checks (lint, test, build)"
# >>> project commands: written at setup, one command per line
# npm ci
# npm run lint
# npm test
# npm run build
# <<< project commands

step "Security audit"
# >>> security audit: written at setup
# npm audit --audit-level=high
# <<< security audit

printf '\nteamwork_310 CI passed.\n'
