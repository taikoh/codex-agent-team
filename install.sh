#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CODEX_DIR="$HOME/.codex"
AGENTS_DIR="$CODEX_DIR/agents"
SKILLS_DIR="$HOME/.agents/skills"
CONFIG="$CODEX_DIR/config.toml"

AGENTS=(architect frontend backend tester reviewer)

echo "========================================"
echo "  Codex Agent Team Installer"
echo "========================================"

# --------------------------------------------------
# 1. Check required files
# --------------------------------------------------

echo
echo "[1/5] Checking installation files..."

for file in "$ROOT/AGENTS.md" "$ROOT"/agents/*.toml; do
    if [[ ! -f "$file" ]]; then
        echo "ERROR: Missing file: $file" >&2
        exit 1
    fi
done

for agent in "${AGENTS[@]}"; do
    if [[ ! -f "$ROOT/agents/$agent.toml" ]]; then
        echo "ERROR: Missing agent: $agent" >&2
        exit 1
    fi
done

# Validate existing agent registrations before creating any symlinks.
if [[ -f "$CONFIG" ]]; then
    for agent in "${AGENTS[@]}"; do
        if grep -Eq "^\\[agents\\.$agent\\]$" "$CONFIG"; then
            expected="config_file = \"agents/$agent.toml\""
            if ! grep -Fq "$expected" "$CONFIG"; then
                echo "ERROR: Existing agent registration needs manual review: $agent" >&2
                exit 1
            fi
        fi
    done
fi

# --------------------------------------------------
# 2. Create directories
# --------------------------------------------------

echo
echo "[2/5] Preparing directories..."

mkdir -p "$CODEX_DIR" "$AGENTS_DIR" "$SKILLS_DIR"

# --------------------------------------------------
# 3. Safely create symbolic links
# --------------------------------------------------

safe_link() {
    local source="$1"
    local destination="$2"

    if [[ -L "$destination" ]]; then
        local current
        current="$(readlink -f "$destination" || true)"

        if [[ "$current" == "$(readlink -f "$source")" ]]; then
            echo "Already linked: $destination"
            return
        fi

        echo "ERROR: Conflicting symbolic link: $destination" >&2
        echo "Resolve it manually before continuing." >&2
        exit 1
    fi

    if [[ -e "$destination" ]]; then
        echo "ERROR: Existing file or directory: $destination" >&2
        echo "Back it up or merge it manually before continuing." >&2
        exit 1
    fi

    ln -s "$source" "$destination"
    echo "Linked: $destination"
}

echo
echo "[3/5] Linking global instructions and agents..."

safe_link "$ROOT/AGENTS.md" "$CODEX_DIR/AGENTS.md"

for agent in "${AGENTS[@]}"; do
    safe_link \
        "$ROOT/agents/$agent.toml" \
        "$AGENTS_DIR/$agent.toml"
done

# --------------------------------------------------
# 4. Install custom skills
# --------------------------------------------------

echo
echo "[4/5] Linking custom skills..."

for skill in "$ROOT"/skills/*; do
    [[ -d "$skill" ]] || continue

    name="$(basename "$skill")"
    destination="$SKILLS_DIR/$name"

    if [[ -e "$destination" || -L "$destination" ]]; then
        if [[ -L "$destination" ]] &&
           [[ "$(readlink -f "$destination" || true)" == "$(readlink -f "$skill")" ]]; then
            echo "Already linked: $name"
        else
            echo "Preserving existing skill: $name"
        fi
        continue
    fi

    ln -s "$skill" "$destination"
    echo "Linked skill: $name"
done

# --------------------------------------------------
# 5. Register agents in config.toml
# --------------------------------------------------

echo
echo "[5/5] Checking Codex agent registrations..."

# Create the configuration file if it does not exist.
touch "$CONFIG"

# Check whether a TOML section exists.
has_section() {
    local section="$1"

    grep -Eq "^[[:space:]]*\[$section\][[:space:]]*(#.*)?$" "$CONFIG"
}

# Extract the config_file value from a specific agent section.
get_agent_config_file() {
    local agent="$1"

    awk -v section="agents.$agent" '
        /^[[:space:]]*\[/ {
            current = $0
            sub(/^[[:space:]]*\[/, "", current)
            sub(/\].*$/, "", current)
            gsub(/[[:space:]]/, "", current)
            next
        }

        current == section &&
        /^[[:space:]]*config_file[[:space:]]*=/ {
            value = $0
            sub(/^[^=]*=[[:space:]]*/, "", value)
            sub(/[[:space:]]*#.*/, "", value)
            gsub(/^[[:space:]]*["\047]|["\047][[:space:]]*$/, "", value)
            print value
            exit
        }
    ' "$CONFIG"
}

# Check existing registrations before changing config.toml.
for agent in "${AGENTS[@]}"; do
    if has_section "agents.$agent"; then
        existing="$(get_agent_config_file "$agent")"
        expected="agents/$agent.toml"

        if [[ "$existing" != "$expected" ]]; then
            echo "ERROR: Conflicting registration for $agent" >&2
            echo "Expected: $expected" >&2
            echo "Found: ${existing:-<missing>}" >&2
            exit 1
        fi
    fi
done

# Prepare only the missing configuration sections.
NEW_CONFIG=""

if ! has_section "agents"; then
    NEW_CONFIG+=$'\n[agents]\n'
    NEW_CONFIG+="max_threads = 6"$'\n'
    NEW_CONFIG+="max_depth = 2"$'\n'
fi

for agent in "${AGENTS[@]}"; do
    if has_section "agents.$agent"; then
        echo "Already registered: $agent"
        continue
    fi

    NEW_CONFIG+=$'\n'
    NEW_CONFIG+="[agents.$agent]"$'\n'
    NEW_CONFIG+="description = \"Specialist $agent agent\""$'\n'
    NEW_CONFIG+="config_file = \"agents/$agent.toml\""$'\n'

    echo "Preparing registration: $agent"
done

# Modify config.toml only when necessary.
if [[ -n "$NEW_CONFIG" ]]; then
    BACKUP="$CONFIG.backup.$(date +%Y%m%d-%H%M%S)"

    cp -p "$CONFIG" "$BACKUP"
    echo "Configuration backup: $BACKUP"

    printf '%s\n' "$NEW_CONFIG" >> "$CONFIG"

    echo "Updated Codex configuration."
else
    echo "All agents are already registered."
    echo "No configuration changes required."
fi

echo
echo "========================================"
echo " Installation completed successfully!"
echo "========================================"
echo
echo "Configured:"
echo " - Global AGENTS.md"
echo " - 5 specialist agents"
echo " - Custom development skills"
echo " - Codex agent registrations"
echo "Configured concurrency (existing values are preserved):"
awk '/^\\[agents\\]$/ { show=1; next } /^\\[/ { show=0 } show && /^[[:space:]]*(max_threads|max_depth)[[:space:]]*=/ { print "  " $0 }' "$CONFIG"
echo "Runtime agent activation still requires a Codex smoke test."
echo
echo "Restart Codex to load any changes."
