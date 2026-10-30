#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="$ROOT/skills-manifest.txt"
SKILLS_DIR="$HOME/.agents/skills"
UI_SKILL="$SKILLS_DIR/ui-ux-pro-max/SKILL.md"
UI_PACKAGE='ui-ux-pro-max-cli@2.15.0'

if [[ ! -f "$MANIFEST" ]]; then
  printf 'ERROR: Missing manifest: %s\n' "$MANIFEST" >&2
  exit 1
fi
if ! command -v node >/dev/null 2>&1 || ! command -v npx >/dev/null 2>&1; then
  echo 'ERROR: Node.js and npx must be installed first.' >&2
  exit 1
fi

# Validate all entries before any third-party installation takes place.
declare -a SOURCES=() SKILLS=()
declare -A SEEN=()
line_number=0
while IFS= read -r line || [[ -n "$line" ]]; do
  ((line_number+=1))
  [[ "$line" =~ ^[[:space:]]*(#|$) ]] && continue
  if [[ "$line" != *'|'* || "$line" == *'|'*'|'* ]]; then
    printf 'ERROR: Invalid manifest line %d: %s\n' "$line_number" "$line" >&2
    exit 1
  fi
  source="${line%%|*}"
  skill="${line#*|}"
  if [[ ! "$source" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ || ! "$skill" =~ ^[A-Za-z0-9_.-]+$ ]]; then
    printf 'ERROR: Invalid manifest line %d: %s\n' "$line_number" "$line" >&2
    exit 1
  fi
  if [[ -n "${SEEN[$skill]:-}" ]]; then
    printf 'ERROR: Duplicate skill %s on line %d\n' "$skill" "$line_number" >&2
    exit 1
  fi
  SEEN[$skill]=1
  SOURCES+=("$source")
  SKILLS+=("$skill")
done < "$MANIFEST"

# Avoid regex whitespace pitfalls in confirmation parsing.
confirm() {
  local answer
  read -r -p "$1 [y/N] " answer || return 1
  case "$answer" in y|Y|yes|YES|Yes) return 0 ;; *) return 1 ;; esac
}

printf '\nCodex skills installer — %d manifest entries\n' "${#SKILLS[@]}"
echo 'Third-party installations require confirmation.'
failed=0
for i in "${!SKILLS[@]}"; do
  source="${SOURCES[$i]}"
  skill="${SKILLS[$i]}"
  if [[ -f "$SKILLS_DIR/$skill/SKILL.md" ]]; then
    printf 'Already installed: %s\n' "$skill"
    continue
  fi
  printf '\nMissing: %s (source: %s)\n' "$skill" "$source"
  if confirm "Install $skill globally for Codex from $source?"; then
    if ! npx skills@latest add "$source" --skill "$skill" --agent codex --global --yes; then
      printf 'ERROR: Installation failed: %s\n' "$skill" >&2
      failed=1
    elif [[ ! -f "$SKILLS_DIR/$skill/SKILL.md" ]]; then
      printf 'ERROR: Skill file missing after installation: %s\n' "$skill" >&2
      failed=1
    fi
  else
    printf 'Skipped: %s\n' "$skill"
  fi
done

printf '\nUI/UX Pro Max\n'
if [[ -f "$UI_SKILL" ]]; then
  echo 'Already installed: ui-ux-pro-max'
else
  printf 'Missing: ui-ux-pro-max (CLI: %s)\n' "$UI_PACKAGE"
  if confirm "Download and run $UI_PACKAGE via npx to install globally?"; then
    if ! npx --yes --package="$UI_PACKAGE" uipro init --ai universal --global; then
      echo 'ERROR: UI/UX Pro Max installation failed.' >&2
      failed=1
    elif [[ ! -f "$UI_SKILL" ]]; then
      echo 'ERROR: UI/UX Pro Max SKILL.md not found after installation.' >&2
      failed=1
    fi
  else
    echo 'Skipped: ui-ux-pro-max'
  fi
fi

printf '\nVerification\n'
missing=0
for skill in "${SKILLS[@]}"; do
  if [[ ! -f "$SKILLS_DIR/$skill/SKILL.md" ]]; then
    printf 'MISSING skill: %s\n' "$skill"
    missing=1
  fi
done
for skill in backend-quality test-and-review ui-ux-quality; do
  if [[ ! -f "$SKILLS_DIR/$skill/SKILL.md" ]]; then
    printf 'MISSING custom skill: %s (run bash install.sh)\n' "$skill"
    missing=1
  fi
done
if [[ ! -f "$UI_SKILL" ]]; then
  echo 'MISSING skill: ui-ux-pro-max'
  missing=1
fi
if [[ ! -f "$HOME/.codex/AGENTS.md" ]]; then
  echo 'MISSING global Codex AGENTS.md (run bash install.sh)'
  missing=1
fi
for agent in architect frontend backend tester reviewer; do
  if [[ ! -f "$HOME/.codex/agents/$agent.toml" ]]; then
    printf 'MISSING agent: %s (run bash install.sh)\n' "$agent"
    missing=1
  fi
done
if [[ ! -f "$HOME/.codex/config.toml" ]]; then
  echo 'MISSING ~/.codex/config.toml'
  missing=1
else
  for agent in architect frontend backend tester reviewer; do
    if ! grep -Eq "^\[agents\.$agent\][[:space:]]*$" "$HOME/.codex/config.toml"; then
      printf 'MISSING config registration: %s\n' "$agent"
      missing=1
    fi
  done
fi
if ((failed || missing)); then
  echo 'Verification incomplete. Review errors above.' >&2
  exit 1
fi
echo 'Verification passed: agent files, registrations, global instructions, and required skills found.'
echo 'Note: Codex authentication, multi-agent feature activation, and skill versions are not verified.'
