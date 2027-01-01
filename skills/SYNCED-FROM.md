# Provenance: Synced From `camwyn-agent-skills`

This kit carries a **curated second-brain subset** of the
[`camwyn-agent-skills`](https://github.com/Camwyn-Co/camwyn-agent-skills) repo (public), refreshed
in dated batches rather than copied on every change. The copied files are identical to the
source except the installer banner lines.

- **Source repo:** [`Camwyn-Co/camwyn-agent-skills`](https://github.com/Camwyn-Co/camwyn-agent-skills)
- **Last refresh:** 2027-01-01, from source commit `a5a77dd`.

## What's in the subset

- `skills/obsidian-rag/`: setup, project-init, rag-grounding, auto-sync, decision-sync, index,
  vault-audit and mirror, plus `obsidian-config.json.example` and `templates/AI-CONTEXT.md.example`.
- `rules/obsidian-live-sync.md` and `rules/content-mirror-sync.md`.
- `hooks/`, `bin/`, `scripts/` (audit-vault, obsidian-post-commit, post-commit) and
  `install.ps1` / `install.sh`.

Kit-only files, not synced: `scripts/setup-windows.ps1`, `scripts/setup-mac.sh`, `connectors/`,
`vault-template/` and `.github/`.

**Not included on purpose:**
- `skills/wrap/` — an end-of-day close-out routine, out of scope for a starter kit.
- The source repo's other `rules/` (commit style, UI gates, site-audit and publishing cadences)
  — workflow preferences of the source repo's owner, not part of the second-brain workflow.
- Anything under the source repo's `retired/`.

## 2027-01-01 refresh

- Removed: `obsidian-digest`, `obsidian-status`, `scripts/generate-digest.*`, the `digest`
  command in `obsidian-sync`, and `connectors/antigravity-ide/`. The installers no longer
  write to `~/.gemini/config/skills`.
- The skills now assume one provider, the headless `obsidian-mcp` server: the Local REST API
  and in-app plugin providers, Canvas/Mermaid/Dataview output, and worktree/org routing are gone,
  along with their config keys.
- The skills describe vault operations in plain terms ("read the note, then edit it with the
  version check") instead of naming one MCP server's tools.
- The AI Constitution defaults to `AI-CONTEXT.md` at the vault root everywhere;
  `vault-template/AI CONTEXT.md` was renamed to match.
- The installers never delete a real file in `~/.agents/rules` or overwrite one in `~/.agents/hooks`;
  a differing one is skipped and reported.
- New, all opt-in: SessionStart checks for a Publishing Calendar note and Syncthing sync health,
  project aliases that point at a full vault path, and queue flushes that keep skipped items.

## Earlier syncs (history)

- **Synced:** 2026-09-11 (source repo HEAD at sync time: `bdb0a4c`, plus uncommitted
  same-session edits to `obsidian-setup`, `obsidian-project-init`, `obsidian-rag-grounding`,
  `obsidian-config.json.example`, and `templates/AI-CONTEXT.md.example` — verify against the
  next commit after `bdb0a4c` if you need the exact diff)
- **Also synced 2026-09-11:** `install.ps1` / `install.sh` gained multi-target detection
  (installs to `~/.agents/skills` always, `~/.claude/skills` only if Claude Code/Desktop is
  detected or the user opts in) — this change originated *here* in the public kit and was
  copied back to `camwyn-agent-skills`, banner text aside. Sync isn't only one direction.
- **Also synced 2026-09-11:** New `rules/content-mirror-sync.md` and `skills/obsidian-rag/
  obsidian-mirror/` — a declared, kept-in-sync (not collapsed) repo↔vault content mirror
  pattern, for anyone (a journalist, blogger, or anyone cross-referencing) who wants full
  independent copies of something in both places on purpose. `obsidian-vault-audit` gained a
  seventh diagnostic vector, Mirror Drift, to catch it if a declared pair diverges. Built after
  this exact gap bit the project itself: a blog post and its vault dispatch copy drifted
  silently because neither declared the other, and no tool existed to notice.
- **Also synced 2026-09-12:** New `obsidian-status` skill (`/obsidian-status` — on-demand,
  ephemeral "what needs my attention" briefing: vault health, mirror drift, inbox backlog with
  a filing offer, open project tasks; not scheduled, not written to a file, distinct from
  `obsidian-digest`'s recorded periodic rollup). `obsidian-vault-audit` gained an eighth
  vector, Inbox Backlog — deterministic (in `audit-vault.ps1`/`.sh`, not agent-driven like
  Mirror Drift), flags notes in `00-INBOX/` older than `inbox.stale_after_days` (default 7,
  matching BASB's actual weekly-review cadence), excluding `00-INBOX/Processed/`. New config
  keys `para.inbox_dir`, `inbox.stale_after_days`, `inbox.processed_subfolder` — closes a real
  gap where nothing in this suite previously knew the inbox convention existed at all. Verified
  by testing against real stale/fresh/processed notes in the live vault, not just parsed —
  caught two real bugs in the process: a non-ASCII emoji breaking under Windows PowerShell
  5.1's file encoding (mojibake, not a hypothetical), and a `$Matches`-based date regex that
  silently fell back to file mtime instead of the frontmatter `created:` date.
- **Also synced 2026-09-11:** `install.ps1` / `install.sh` gained a third detection-based
  target, `~/.gemini/config/skills`, for Antigravity — confirmed directly against Antigravity
  itself (not assumed from docs) that it reads both a global `~/.gemini/config/skills/<name>/
  SKILL.md` and a project-level `<repo>/.agents/skills/` walking up to the git root. The blog
  post's claim that Antigravity "connects to the exact same vault using custom agent skills"
  checks out — unlike the ChatGPT claim below, this one didn't need correcting.
- **Correction, same day:** initial web research suggested ChatGPT Desktop might read
  `.agents/skills` the same way Codex does (OpenAI's docs conflate "ChatGPT desktop app,
  Codex CLI, and IDE extension" as one Skills feature). Verified directly against ChatGPT
  itself: `.agents/skills` is Codex-only. ChatGPT's own Skills feature is upload-only (`.zip`
  via Plugins → Skills → Create → Upload) and limited to Business/Enterprise/Healthcare/Edu
  accounts — not personal Free/Plus/Pro. The custom-instructions snippet in
  `connectors/chatgpt-desktop/form-instructions.md` remains the real substitute for most
  ChatGPT users, not a fallback pending a better option.

## Keeping this in sync

There is no CI job or submodule doing this automatically, on purpose — a submodule would
silently break (empty folder, no error) for anyone who clones this kit without
`--recurse-submodules` or downloads it as a GitHub zip — the realistic path for this kit's
non-technical target audience. A deliberate copy avoids that failure mode.

Refreshes happen as batches, not per change (see ADR-20270101-1400 in the vault's
`camwyn-agent-skills` decision log, which supersedes the same-session copy rule of
ADR-20260911-1900):
1. Decide what belongs in the subset and confirm it is still generic (no hardcoded paths,
   domains, venture names or server details).
2. Copy the files over, replacing the existing copies, and re-apply the installer banner lines.
3. Align this kit's README with what is now included.
4. Update "Last refresh" above with the date and source commit, and add a dated section.
