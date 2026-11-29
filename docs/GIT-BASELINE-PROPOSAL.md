# Initial Git baseline — proposal for owner approval

Nothing has been committed. This document records the audit and the exact proposal that awaits approval.

## Audit

| Item | Finding |
|---|---|
| Repository root | `F:/Game-Development/Dewabhumi-Godot` |
| Git version | 2.56.0.windows.2 (bundled with the desktop agent) |
| Commits | none (`HEAD` is unborn); every path is untracked |
| Index | empty (`git ls-files` returns 0 paths) |
| `.git` size | 489 MB of unreferenced loose objects, left by earlier `git add` attempts that were never committed |
| User identity | `user.name` and `user.email` are **unset** in global and local config |
| `.gitignore` before this pass | `/.godot/`, `/.local/`, `/references/*.import` only |
| Git LFS | installed, `git-lfs 3.8.0` |
| Credentials | none found. No `.env`, key or credential file in the working tree; `export_presets.cfg` contains export paths only |
| Working tree size | 13 GB total; 11 GB in the ignored `.local/` (Godot editor build, checkpoints, exports) |
| Candidate size | 938 MB excluding `.git`, `.local`, `.godot` |
| Files over 50 MB | none |

Binary composition of the candidate set:

| Type | Size | Notes |
|---|---|---|
| `.png` | 759 MB | 350 files: 1K PBR surfaces and evidence screenshots |
| `.mp4` | 39 MB | evidence captures from P03–P05 |
| `.glb` | 30 MB | runtime meshes, including authored vegetation and buildings |
| `.blend` | 14 MB | editable masters (author project geometry) |
| `.wav` | 13 MB | evidence audio and the river loop |
| `.jpg` | 12 MB | reference imagery and some evidence |
| `.ogg` | 196 KB | ambience and event audio |

## Proposed `.gitignore` (already written to the working tree)

```
/.godot/          *.translation
/.local/          /.freebuff/
.DS_Store         Thumbs.db      desktop.ini      *.swp      *~
*.exe  *.pck  *.console.exe  export_output/
*.tmp  *.temp  /tmp/
.env  .env.*  *.secret  *.key  *.pem  credentials.json
/references/*.import
```

Deliberately **not** ignored: `*.import`, `*.uid`, `project.godot`, `export_presets.cfg`, `addons/**`,
`assets/**`, `resources/**`, `scenes/**`, `tools/**`, `tests/**`, `world/**`, `docs/**`, `references/**`.
Godot 4.4+ needs `.uid` and `.import` sidecars to keep stable resource identity.

## Proposed LFS policy

Track binary media and source meshes through Git LFS so the clone stays workable:

```
*.png  *.jpg  *.jpeg  *.exr  *.glb  *.blend  *.wav  *.mp4  *.ogg
```

- `git lfs install --local` (repo-only, does not touch global config).
- If you would rather keep the ~700 MB of evidence PNGs out of LFS, the alternative is to track only
  `assets/**` binaries and add `docs/evidence/**` to `.gitignore`, keeping evidence on disk and in the
  phase documents. That loses reproducible visual history in version control.

## Proposed initial commit contents

One commit, everything that is currently useful and not machine-local:

1. **Engine and project**: `project.godot`, `export_presets.cfg`, `.gitignore`, `.gitattributes` (new).
2. **Source**: `scenes/`, `world/`, `resources/`, `tests/`, `tools/`, `addons/` (Terrain3D, Waterways).
3. **Author assets**: `assets/` — 140 MB, including GLBs, Blender masters, 1K PBR surfaces, audio.
4. **Documentation**: `AGENTS.md`, `README.md`, `docs/**` (73 markdown files plus evidence media).
5. **Reference imagery**: `references/` (4.2 MB; the primary Land & Liege reference is reference-only and is
   not distributed as a game asset).

Excluded from the commit: `.local/` (11 GB of builds, checkpoints, exports), `.godot/`, `.freebuff/`.

Commit message proposal:

```
Dewabhumi: baseline through ART-01C (P00-P06, ART-00..ART-01C)

Initial versioned snapshot of the Nepal-inspired pastoral settlement
strategy prototype: world generation, construction, simulation, agriculture,
livestock, progression and the reviewed ART-01C environment pass.

No remote is configured and nothing will be pushed.
```

## Commands that will run after approval

```bash
git lfs install --local
git add .gitattributes .gitignore
git add -A
git status --short | head        # review
git commit -m "Dewabhumi: baseline through ART-01C (P00-P06, ART-00..ART-01C)"
```

Optional but recommended, and **only with explicit approval** because it rewrites object storage:
`git gc --prune=now` to drop the 489 MB of unreferenced loose objects left by earlier aborted adds.

## Decisions I need from you

1. **Commit identity.** `user.name` / `user.email` are unset. Supply them, or approve a repository-local
   placeholder such as `Dewabhumi Developer <dev@dewabhumi.local>`.
2. **Evidence media in LFS** (recommended) or excluded from version control?
3. **Loose-object cleanup** with `git gc --prune=now` (recommended, safe while no commits exist) or leave
   the 489 MB alone?
