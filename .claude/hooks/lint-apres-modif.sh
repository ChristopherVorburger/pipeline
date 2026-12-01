#!/bin/bash
# PostToolUse sur Edit|Write : lance ESLint sur le fichier que l'agent vient de modifier.
fichier=$(jq -r '.tool_input.file_path // empty')
case "$fichier" in
  *.ts|*.tsx|*.js|*.jsx) ;;
  *) exit 0 ;;
esac
racine=$(git -C "$(dirname "$fichier")" rev-parse --show-toplevel) || exit 1
cd "$racine" || exit 1
if ! sortie=$(pnpm exec eslint --max-warnings 0 --no-warn-ignored "$fichier" 2>&1); then
  echo "Lint en échec sur $fichier :" >&2
  echo "$sortie" >&2
  exit 2
fi
exit 0
