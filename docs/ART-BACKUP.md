# MERCY art backup (private GitHub repos)

The game itself (code + every asset the game loads) lives in the public repo
https://github.com/King3000-data/mercy . The big working files behind the art
(`C:/Projects/Personal/Games/mercy-workfiles`, ~20 GB) are backed up to five
**private** repos. Made 11-12 Dec 2026. Shortcuts: `Desktop/MERCY/GitHub - <repo>.url`.

| Repo | Holds (folders from mercy-workfiles) | Size pushed |
|---|---|---:|
| [mercy-art-characters-charts](https://github.com/King3000-data/mercy-art-characters-charts) | `charts/` (character-bible chart drafts, fix1211, rejected, busts, refs) | ~3.5 GB |
| [mercy-art-characters](https://github.com/King3000-data/mercy-art-characters) | `draw/`, `portraits_cel/`, `portraits_paint/`, `portraits_raw/`, `portraits_old_backup/`, `hudfaces/`, `artist/` (minus downloaded zips), plus `_from-game-repo-gitignored/` (see below) | ~1.9 GB |
| [mercy-art-env](https://github.com/King3000-data/mercy-art-env) | `lookdev/`, `envassets/`, `style-belmont/` (minus builds), `church4/` + `combat4/` (scripts only), `gen/`, `meshy/`, `blender-mcp/`, `bc_official/`, `bc_refs_research/`, `bc_refs_user/`, `bc_research_pages/`, `stylecmp/`, `_loose/`, `fix/` (scripts/notes/logs only), `RESUME-THURSDAY.md`, `godot` (launcher script) | ~1.1 GB |
| [mercy-audio](https://github.com/King3000-data/mercy-audio) | `mercy_sfx/` (our scripts, recipes, `work/out` built SFX, probes; minus downloaded packs and decode cache), `music_v06/`, `fire_amb/` | ~0.42 GB |
| [mercy-captures](https://github.com/King3000-data/mercy-captures) | `caps/` (all capture/QA shots, logs, `autosave.sh` and other scripts) | ~0.9 GB |

Each repo has `README.md` (folder sizes), `EXCLUDED.md` (every excluded path, size and reason),
`TOO_BIG.md` (files over 95 MB; none were needed) and, where relevant, `SOURCES.md`
(download links + licences for packs left out).

## Not backed up, and why

| What | Size | Why |
|---|---:|---|
| `fix/v03,v04,v05/zipsmoke`, `fix/v05/unzip`, `fix/zipcheck`, `style-belmont/package-verify*` | ~5.6 GB | Old exported game builds (MERCY.exe 104 MB / .pck 615-742 MB, over GitHub's 100 MB limit). Rebuildable from the mercy repo at that commit. |
| `fix/**` screenshots/frames (walk*, boss*, ch*, shots*, look) | ~1.5 GB | Test captures of old builds; only fix scripts/notes/logs are kept. |
| `mercy_sfx/src/` | 1.3 GB | Downloaded third-party SFX packs (OpenGameArt, Freesound, Kenney): links + licences in mercy-audio `SOURCES.md`. |
| `mercy_sfx/work/dec/` | 2.8 GB | WAVs decoded from `src/` by `mercy_sfx/decode.py` (regenerable). |
| `artist/*.zip` | 0.93 GB | MakeHuman asset packs + MPFB 2.0.18 zip, re-downloadable: links + licences in mercy-art-characters `SOURCES.md`. |
| `chr-enemies/` (whole folder), `church4/prof/`, `combat4/prof/` | ~0.9 GB | Chrome browser profiles left by test helpers: cache only, no art, and may contain cookies/session tokens, so they must not be uploaded. |
| `__pycache__/`, `*.pyc`, `artist/rt/.godot/` | ~0.1 GB | Caches (regenerated automatically). |
| `HEAVY.lock`, `quat/`, `ptest/`, `ptest_out/` | small | Skipped by instruction (lock/probe scratch). |

BC reference folders (`bc_*`) are research only: they are in the PRIVATE mercy-art-env repo and must
never be added to the public mercy repo.

## Game assets check (11 Dec 2026)

- All 4,067 tracked files under `godot/assets/`, `docs/character-bible/` and `docs/design/level-art/`
  match GitHub (local HEAD = origin/main = `1250216`, no modified art files, no LFS pointers).
- 983 `res://` paths referenced by the game's scripts/scenes are tracked.
- **Gitignored but loaded by the game:** `godot/assets/characters/elias/elias_modular.glb` (54 MB,
  the player + every enemy + NPCs load it; never committed) and `godot/assets/characters/cast_r4/`
  (137 MB, portrait studio only). Copies are in mercy-art-characters under
  `_from-game-repo-gitignored/` (same relative paths).
- New, still-untracked work at check time (picked up by the 30-min auto-save, `git add -A`):
  `godot/assets/env/church/church_{aumbry,candlestick,portal,votive_stand}*`, `godot/assets/env/town/`,
  `godot/shaders/actors/smoke_beast.gdshader` (preloaded by enemy.gd), `docs/design/level-sheets/`.

## Restore

```
cd C:/Projects/Personal/Games/mercy-workfiles   # or any empty folder
git clone https://github.com/King3000-data/mercy-art-characters-charts.git
git clone https://github.com/King3000-data/mercy-art-characters.git
git clone https://github.com/King3000-data/mercy-art-env.git
git clone https://github.com/King3000-data/mercy-audio.git
git clone https://github.com/King3000-data/mercy-captures.git
```
Then copy each repo's folders (they keep their original names, e.g. `charts/`, `draw/`) back into
`mercy-workfiles/`. Copy `mercy-art-characters/_from-game-repo-gitignored/godot/...` into the mercy repo
at the same paths. For audio, re-download `mercy_sfx/src/` per SOURCES.md, then run
`python decode.py` and `python build_sfx.py` in `mercy_sfx/`.

## Updating the backup

Working copies live in `C:/Projects/Personal/Games/mercy-backup/<repo>/` (copied snapshots; git never
points at mercy-workfiles). Re-run, at low priority:
```
cd C:/Projects/Personal/Games/mercy-backup/_tools
python build.py copy all          # re-copies changed/new files only
python build.py git <repo>        # commits new files in <=1.4 GB batches and pushes each
```
`build.py` holds the include/exclude rules (a copy is in mercy-art-env `_backup-tools/`). Note: it adds new and changed files; deleted
files in mercy-workfiles are not removed from the backup.
