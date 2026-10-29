#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="$ROOT/skills-manifest.txt"
SKILLS_DIR="$HOME/.agents/skills"

if [[ ! -f "$MANIFEST" ]]; then
    echo "Missing skills manifest: $MANIFEST" >&2
    exit 1
fi

if ! command -v node >/dev/null 2>&1 ||
   ! command -v npx >/dev/null 2>&1; then
    echo "Node.js and npx are required." >&2
    exit 1
fi

echo "======================================"
echo " Codex Third-Party Skills Installer"
echo "======================================"
echo
echo "Skills will be installed globally for Codex."
echo "Review third-party sources before proceeding."
echo

while IFS='|' read -r source skill || [[ -n "${source:-}" ]]; do

    # Ignore comments and empty lines.
    [[ -z "${source//[[:space:]]/}" ]] && continue
    [[ "$source" =~ ^[[:space:]]*# ]] && continue

    if [[ -z "${skill:-}" ]]; then
        echo "Invalid manifest entry: $source" >&2
        exit 1
    fi

    if [[ -e "$SKILLS_DIR/$skill" ]]; then
        echo "Already installed: $skill"
        continue
    fi

    echo
    echo "Source: $source"
    echo "Skill:  $skill"

    read -r -p "Install this skill? [y/N] " answer

    if [[ ! "$answer" =~ ^[Yy]$ ]]; then
        echo "Skipped: $skill"
        continue
    fi

    npx skills@latest add "$source" \
        --skill "$skill" \
        --agent codex \
        --global

done < "$MANIFEST"

echo
echo "======================================"
echo " UI/UX Pro Max"
echo "======================================"

if [[ -f "$SKILLS_DIR/ui-ux-pro-max/SKILL.md" ]]; then
    echo "Already installed: ui-ux-pro-max"
else
    echo "UI/UX Pro Max is not installed."

    read -r -p "Install UI/UX Pro Max globally? [y/N] " answer

    if [[ "$answer" =~ ^[Yy]$ ]]; then
        if command -v uipro >/dev/null 2>&1; then
            uipro init --ai universal --global
        else
            echo "UI/UX Pro Max CLI is not installed."
            echo "Install the reviewed ui-ux-pro-max-cli package first."
        fi
    else
        echo "Skipped: UI/UX Pro Max"
    fi
fi

echo
echo "Skill installation finished."
