# Codex agent team starter

Portable global instructions, role briefs and three starter skills for Linux Codex.

## Install

Review the files first. Run `bash install.sh` from this folder. The installer symlinks global `AGENTS.md` into `~/.codex/AGENTS.md` and skill directories into `~/.agents/skills/`. It refuses to overwrite an existing regular global instructions file and skips existing regular skill folders. Restart Codex and verify that skills are discovered.

## Roles

`roles/*.md` are reusable role briefs, **not** automatically registered native subagents. Confirm the current desktop app's agent configuration mechanism before registering them. You can also explicitly ask the main Codex agent to follow these roles sequentially.

## External skills

From a trusted project directory, `npx skills@latest add mattpocock/skills` is the upstream install command; select Codex and the desired skills. Inspect third-party skill contents and scripts first. Choose global or project scope deliberately and keep versioned copies of skills you want to synchronize.

## Cross-device sync

Create a private Git repository containing this folder, push it, clone on the second computer, then run `bash install.sh` there. Never commit tokens, `.env`, credentials, or machine-specific configuration. Existing Codex app settings are not overwritten by this starter.

## Test prompt

`Read my global AGENTS.md and list the available skills. Then outline a small Express + EJS task tracker with an accessible responsive UI, API routes and Jest/Supertest tests. Do not modify files yet. Identify which roles and skills you would use.`
