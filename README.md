# Codex Agent Team

Portable Codex orchestration setup for Linux with five registered specialists: `architect`, `backend`, `frontend`, `tester`, and `reviewer`.

## Install

Review repository files and external skills before installation. Run:

```bash
bash install.sh
bash install-skills.sh
```

`install.sh` links `AGENTS.md`, agent TOML files, and bundled custom skills into Codex directories and registers agents in `~/.codex/config.toml`. It preserves existing concurrency settings and backs up configuration before editing. Restart Codex afterward.

`install-skills.sh` offers opt-in installation of third-party skills listed in `skills-manifest.txt`, plus UI/UX Pro Max.

## Team and workflow

The orchestrator owns requirements, coordination, integration, and delivery. It prefers the five named specialists but may use built-in workers when necessary; this is not a strict whitelist.

New projects: `grill-with-docs` requirements interview → explicit scope confirmation → architect plan → backend/frontend implementation → tester verification → independent reviewer → corrections → delivery. Agent handoffs and phase quality gates are defined in `AGENTS.md`.

Frontend defaults to EJS, HTML, CSS, and vanilla JavaScript. Tailwind CSS and Bootstrap are allowed when appropriate. React, Vue, and Next.js require explicit approval.

## Runtime verification

In a disposable project, ask Codex: "Read global AGENTS.md. List the five registered specialists, then delegate a read-only architecture assessment to the named architect. Report which agent actually ran. Do not modify files."

Confirm the named agent was invoked. Follow up with a small implementation and tester/reviewer handoff test. Installation does not prove runtime delegation.

## Cross-device sync

Clone this private repository on each computer and run both installers. Compare `~/.codex/config.toml` agent concurrency settings across devices; existing settings are preserved. Never commit secrets, tokens, or `.env` files.
