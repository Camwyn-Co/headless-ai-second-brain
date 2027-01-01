---
name: obsidian-index
description: >
  Compiles an authoritative master Map of Content (MOC) note (PARA-Index.md)
  connecting all 4 PARA pillars (Projects, Areas, Resources, Archives) in your
  Obsidian vault.
  Use when you want a bird's-eye cockpit of your entire knowledge base or run /obsidian-index.
---

# Obsidian PARA Index & MOC Generator

Scans your entire Obsidian knowledge vault across Tiago Forte's **PARA** architecture (*Projects, Areas, Resources, Archives*) and synthesizes an authoritative, plain-markdown **Map of Content (MOC)** (`PARA-Index.md`) at your vault root.

---

## 1. Trigger & Prerequisites

Run this skill:
- **On-Demand**: When the user asks to "index the vault", "generate an MOC", "create a master index", or runs `/obsidian-index`.
- **Post-Setup**: After running `/obsidian-setup` or bootstrapping a major new repository.

### Configuration Gate
Read `.agents/obsidian-config.json`:
1. Resolve `default_vault` (e.g. `<VaultName>`).
2. Resolve directory paths from `para`:
   - `projects_dir`: defaults to `"Projects"`
   - `areas_dir`: defaults to `"Areas"` (fallback: `legacy_fallbacks.system_dir` or `"System"`)
   - `resources_dir`: defaults to `"Resources"`
   - `archives_dir`: defaults to `"Archives"`

---

## 2. 4-Pillar Vault Discovery

Query the vault across each PARA quadrant:

### A. Projects Discovery (`Projects/`)
1. Search vault for all notes matching `scope: "<projects_dir>"` and `filename: "Overview"`.
2. For each discovered project:
   - Extract project name from parent folder name (e.g. `camwyn-agent-skills`).
   - Read frontmatter: `title`, `tech_stack`, `status`, `repo_path`.
   - Verify companion notes:
     - `Worklog.md`
     - `Tasks.md`
     - `Decisions.md`

### B. Areas Discovery (`Areas/`)
1. Search vault for all notes in `scope: "<areas_dir>"`.
2. Also check `legacy_fallbacks.system_dir` (e.g., `00 Company/` or `System/`).
3. For each note:
   - Extract title, type (`area-directive`), tags, and summary.
   - Categorize into: *Voice & Tone*, *Design Tokens*, *Architecture Principles*, or *Governance*.

### C. Resources Discovery (`Resources/`)
1. Search vault for all notes in `scope: "<resources_dir>"`.
2. Extract reference categories, API contracts, cheat-sheets, and prompt playbooks.

### D. Archives Discovery (`Archives/`)
1. Search vault for all notes in `scope: "<archives_dir>"`.
2. Categorize into:
   - Inactive / Sunset Projects (`Archives/Projects/`)
   - Historical Worklog Rotations (`Archives/Worklogs/` or `<Project>/Worklog-Archive-<YYYY>.md`)
   - Deprecated ADR logs.

---

## 3. Generate Master Map of Content (`PARA-Index.md`)

Write or update `PARA-Index.md` at the vault root (or `<para.system_dir>/PARA-Index.md`):

```markdown
---
title: "Second Brain — PARA Master Index"
type: map-of-content
tags:
  - moc
  - index
  - second-brain
  - para
updated_at: <YYYY-MM-DD HH:MM>
---

# Second Brain — PARA Master Index

Authoritative Map of Content (MOC) connecting all active codebases, operational standards, shared resources, and cold storage archives.

## 🚀 1. Projects (Active Initiatives)

Active codebases, deliverables, and goal-oriented repositories:

| Project | Tech Stack | Status | Quick Links |
|---|---|---|---|
| **[[Projects/<ProjectName>/Overview|<ProjectName>]]** | `<Tech1>, <Tech2>` | `Active` | [[Projects/<ProjectName>/Worklog|Worklog]] · [[Projects/<ProjectName>/Tasks|Tasks]] · [[Projects/<ProjectName>/Decisions|Decisions]] |

---

## 📐 2. Areas (Standards & Directives)

Ongoing responsibilities and standards that govern all initiatives without a fixed end date:

| Standard / Area | Scope | Key Directive Note |
|---|---|---|
| **Voice & Tone** | Copy, documentation, agent dialogue | [[Areas/Tone and Voice|Tone & Voice Guidelines]] |
| **Design System** | UI styling, typography, HSL palettes | [[Areas/Design Tokens|Design System Tokens]] |
| **Architecture** | DRY, modular design, ADR rules | [[Areas/Architecture Principles|Architecture Principles]] |

---

## 📋 3. Vault-Wide Active Tasks

Open items from each active project's `Tasks.md`, grouped by project (written out as plain
markdown at index time):

- **[[Projects/<ProjectName>/Tasks|<ProjectName>]]**: <open task title>, <open task title>

---

## 📚 4. Resources (Reference & Assets)

Reusable technical references, API contracts, prompt packs, and cheatsheets:

- [[Resources/README|Reference Index & Playbooks]]
- *(Discovered resource notes listed here)*

---

## 📦 5. Archives (Cold Storage)

Completed projects, deprecated systems, and rotated historical worklogs:

- [[Archives/README|Archives Index]]
- *(Rotated worklogs: [[Archives/Worklogs/...|Worklog Archives]])*
```

---

## 4. Verification & Output Receipt

Emit a clean, informative receipt in chat:
> 🗺️ **Obsidian PARA Index Generated**:
> - **Master MOC Note**: `[[PARA-Index|PARA-Index.md]]`
> - **Pillars Indexed**: `<P> Projects, <A> Areas, <R> Resources, <Arc> Archives`
