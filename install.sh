#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$HOME/.codex" "$HOME/.agents/skills"
if [[ -e "$HOME/.codex/AGENTS.md" && ! -L "$HOME/.codex/AGENTS.md" ]]; then
  echo "Existing ~/.codex/AGENTS.md detected. Back it up or merge manually first." >&2
  exit 1
fi
ln -sfn "$ROOT/AGENTS.md" "$HOME/.codex/AGENTS.md"
for dir in "$ROOT"/skills/*; do
  name="$(basename "$dir")"
  dest="$HOME/.agents/skills/$name"
  if [[ -e "$dest" && ! -L "$dest" ]]; then
    echo "Skipping existing skill: $dest" >&2
    continue
  fi
  ln -sfn "$dir" "$dest"
done
echo "Installed global instructions and bundled skills. Restart Codex and verify discovery."
echo "Role briefs are templates; configure native subagents separately after verifying your app version."
