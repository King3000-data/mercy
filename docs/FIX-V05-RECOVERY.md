# FIX v0.5 interrupted-session recovery — 2026-12-08

## Scope and verdict

Code/evidence inspection only. No Godot, Blender, import, test, export or perf process was launched; no runtime/test/asset edits, tolerance changes, commit or push. The lead retains the heavy-slot reservation for another child even when no heavy process is visible.

- Working-tree baseline: `1f845c2`; preserve all pre-existing edits, including `game/v3`, DRAW assets and the unfinished cloth experiment.
- Read-only host snapshot at **08:37:34 CST, December 8, 2026**: PowerLineStatus **Online**, BatteryLifePercent **0.8**, **0** Godot/Blender processes. This is not a perf measurement or permission to take the heavy slot.
- **Warm-up: PARTIAL.** Source and historical veil evidence exist; cold-start shader coverage and absence of gameplay hitches are not verified.
- **Cloth symmetry: OPEN.** The earlier same-facing control completed; the *later* experiment timed out. Existing passing test counts do not establish left/right symmetry.
- Latest completed Medium walk remains **16.74 ms average / 20.51 ms p95** (`walk12_med`), not target verification. The existing export/ZIP is stale relative to this working tree. Boss/church polish and final release gates remain open.

Paths below are relative to `godot/` unless prefixed `docs/`. `S` = `C:/Users/Jared King/AppData/Local/hermes/cache/scratch`.

## Recovered evidence, not fresh execution

Transcript: `C:/Users/Jared King/AppData/Local/hermes/cache/delegation/live/deleg_7ac351fa/task-0.log` (tail read first; this is a truncated-per-entry live log, not a complete command archive).

| Historical event | Evidence | Meaning / limit |
|---|---|---|
| Town loading probe | transcript lines 39–40: `PREWARM kinds=4 ms=3850`, `PROBE done=true frames=6 ms=3968 veil=false` | Warm-up coroutine reached its completion marker. Not a cold-cache/perf result. |
| Church loading probe | lines 41–42: `PREWARM kinds=1 ms=2445`, `PROBE done=true frames=6 ms=3288 veil=false` | Same limited conclusion. |
| Same-facing cloth control | lines 55–58: **100.0% of 905 frames within 3 cm; worst 0.000 m; pre-turn 0.0000 m** | Completed before interruption; identical-facing case agreed under that historical metric. Source variant was temporary and is not the current test. |
| Initial-facing/static variants | lines 65–66: preface pre-turn **0.1064 m**; static pre-turn **0.1124 m** | Prefacing alone did not remove the initial discrepancy in those runs. The truncated log does not support reconstructing every variant. |
| Startup-reset diagnostic | lines 69–74: **86.5% of 904 frames within 3 cm; worst 0.677 m; first >3 cm sample 134; reported pre-turn 0.0247 m**; `RESULT 5 tests, 0 failed, 16 asserts` | Early-window improvement, not symmetry solved; full sequence still diverged. See metric limitations below. |
| Final command | lines 75–78: backup `mc2.keep`, multi-command experiment, timeout, interrupted final | No completed outcome recovered. Do not infer success or restore a backup blindly. |
| Earlier on-disk baseline | `S/fix/v05/cloth12.txt`: 70.4% / 904 frames, worst **0.726 m**, early-window **0.0992 m**, 5/0/16 | Directly re-read. The test passed while substantial asymmetry remained. Battery-era timing is not AC budget acceptance. |

Historical images re-opened: `S/fix/v05/pw/slice/veil.png` is an opaque near-black veil with the gold ellipsis and no visible warm-up objects. Both `pw/slice/after.png` and `pw/church/after.png` show **title cards on black**, not gameplay. They do not establish a clean post-title gameplay frame. `pw/church/veil.png` exists but was not visually re-reviewed in this round.

## Warm-up: current source and missing gates

- `scripts/level/slice_level.gd:687–789`: distinct encounter kinds, staged town enemies, FX burst/light/sprite variants, weapons, burning beam and a modular Nuccio stand-in are prepared. `LoadVeil` is layer 120; warm objects are placed near the active camera at scale 0.02; six process frames are awaited, holder is freed, then a 0.25 s veil fade starts.
- `scripts/level/church_level.gd:60,884–893`: now invokes the same warm-up with only `spearman`; overrides extras and town encounter staging with no-ops. Church thieves are **still constructed on demand** by `_spawn_thieves()`; material warming is not spawn-cost elimination.
- **No initial paint barrier:** world/player/people construction precedes `_prewarm()`, and `_stage_all()` plus warm-object construction run synchronously immediately after adding the veil. There is no intervening frame await. The source cannot guarantee that the veil paints before those construction stalls; it only covers subsequent rendered warm frames.
- **No readiness barrier for gameplay/title:** `_ready()` continues immediately; town `_intro_card()` and deferred church `_intro()` do not await `prewarm_done`. Search found only the diagnostic probe reading that flag. Existing intro cutscene locks are not a general loading lock (e.g. town intro already seen). Title timers can overlap warm-up; input/progression suppression during loading is not established.
- **Completion is not pipeline completion:** six `process_frame` waits are a heuristic. No rendered-frame/pipeline counters prove every intended material was drawn/compiled; missing camera also falls through to completion. `prewarm_done` becomes true **before** the veil tween finishes.
- **Probe cannot fail closed:** `scripts/debug/prewarm_probe.gd:25–32` gives up after 600 process frames, waits another 30 frames, prints state and always `quit(0)`. It does not assert readiness, cleanup, image-write success, first visible gameplay or shader coverage. Do not treat exit 0 as the release gate.

No speculative warm-up patch was made in this inspection-only round. Next implementation should separate “veil painted”, “warm draws completed”, “veil removed”, and “input/title released”, rather than relabeling the existing flag as all four.

## Cloth: bounded diagnosis

### What is actually left in the working tree

`assets/characters/mercy_cloth.gd` retains the interrupted experiment:

- `static var dev := {}` with `nocaps`, `noplane`, `noreset`, `noforce` branches.
- An unconditional second-physics-tick `sim.reset()` (`:166–171`) intended to discard startup pose history. It bypasses the wrapper's reset counter and held-pose clear; the test's “two resets” therefore counts facing resets, not every simulator reset.
- Forces and reset decisions run in physics; simulation remains in the skeleton's idle modifier callback. `world_force=false` passes the computed force directly. The earlier force-space A/B is evidence, not a formal engine-coordinate-space proof.

`tests/test_cloth.gd` retains prefacing before attach, `CLOTHDEV` injection, and first-bad-sample logging. It still uses opposite directions `[1.0, -1.0]`; the same-facing temporary substitution is **not** stranded in the current file.

### Confirmed limitations in the measurement

1. **“Pre-turn” is not phase-tagged.** `cmp < 125` counts sampled *process* frames, while the scripted phases advance on physics/process awaits and the sampler keys `Engine.get_process_frames()`. This only defines an early sample window, not the complete idle+jog+sprint interval. The reported 0.0247 m cannot prove all motion before the first turn is below 3 cm.
2. **It measures centroid, not per-chain symmetry.** Tips are converted to `(abs(x), y, z)`, sorted, then summed; `dd = length(ca-cb)/chain_count`. Sorting has no effect on that sum, and opposing errors can cancel. There is no assertion on the whole-sequence 3 cm fraction or per-chain maximum. The only distance assertion is the pre-existing **15 cm early-window bound**, unchanged this round.
3. **Experimental flags persist.** The mirror method adds keys to the static `MercyCloth.dev` dictionary; neither fixture teardown nor runner clears it. A flagged run can contaminate subsequent tests in the same process. `noforce` zeros the applied force after `last_force` is saved, so that diagnostic field is not the applied value in that variant. Disabled capsule/plane branches also construct nodes without attaching/freeing them; do not treat those variants as production-ready switches.
4. **Mock is not the live turn path.** The mock snaps model yaw to 0/PI while moving on X. Live `actor.gd:125–138` derives yaw from the rail tangent and smooths the player turn. The mock's “as in game” comment is too strong. Shared causality with live run-speed/jitter is unproven, and cloth on `elias_bc` does not currently drive the spawned modular Elias.

### Ranked hypotheses for the next authorized diagnostic

1. **Startup pose/facing history contributes to the early transient.** Supported by same-facing equality and the reduced early metric after startup reset; not proven for the whole pre-turn interval. Discriminator: phase-tagged, named-chain samples with identical initial transforms, animation phase and reset schedule, startup reset on/off as the sole variable.
2. **Turn/reset ordering and contacts contribute to later divergence.** Predicted difference appears at named turn/contact transitions despite an equal startup; instrument pre/post-simulator pose and actual visual yaw alongside facing sign. Compare instantaneous mock rotation to the live smoothed turn only after the baseline metric is sound.
3. **Force/collision coordinate behavior or render/physics scheduling contributes.** Preserve the full baseline first; isolate one flag per fresh process and log the *applied* force plus physics/process indices. Do not combine force, plane, capsules and reset changes or claim a cause from the filename alone.

Before any new solver change, fix the observational boundary in an authorized test-edit round: phase labels, direct named-chain comparisons in the defined facing-aligned frame, maximum/RMS errors, actual turn boundaries, and isolated/reset dev state. Keep all existing bounds; do not increase tolerances or omit difficult phases to obtain green.

## Exact next verification step (queued, NOT run)

**First:** obtain the heavy slot from the lead and explicit test authorization. Recheck AC and process ownership; hash the input files/assets. With a clean `CLOTHDEV`, capture the current narrow baseline before modifying the harness:

```bash
G='C:/Users/Jared King/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe'
OUT='C:/Users/Jared King/AppData/Local/hermes/cache/scratch/fix/v05/recovery-baseline'
mkdir -p "$OUT"
CLOTHDEV='' "$G" --headless --path 'C:/Projects/Personal/Games/mercy/godot' res://tests/runner.tscn -- --only=test_cloth > "$OUT/cloth.log" 2>&1
```

Use a new output directory if that one exists. The runner filters **files**, not methods: this runs all five cloth methods, including its timing assertion, hence AC and slot authorization are required. Engine executable path is recovered from the prior transcript, not launched/version-verified this round. A zero exit does **not** close symmetry; retain the actual discrepancy metrics and any SCRIPT ERROR/ERROR lines. Then prepare/run the phase-tagged same-facing and opposite-facing controls above in fresh processes with source hashes, without overwriting the original baseline.

Warm-up follow-up, after a fail-closed probe/readiness barrier is prepared: use the existing `-s res://scripts/debug/prewarm_probe.gd -- scene=res://scenes/slice/slice_level.tscn out=<new-dir>` and church scene `res://scenes/church/church_level.tscn`, always `--fullscreen`. Verify first painted veil, cleanup, first **gameplay** frame, and intro-seen/intro-unseen paths separately. Cold-cache validation must use an isolated cache/profile or copied test project; do not delete the user's live shader cache. Only a native exported cold-start walkthrough can close the shipping hitch claim.

After those gates: resume buckler/prayer/jitter visual audit, boss tree/wall cut-away and value separation, church comparison, three AC perf runs at shipping presets with dynres off, final suite on frozen source, fresh export/ZIP/hash and unzipped native smoke/walkthrough. None is completed by this recovery.

## Inspected source pins (SHA-256, 08:37:34 CST)

These pin the inspected bytes, not the unknown historical temporary test variants:

```text
b972c636bb81176db2d8d45fa1f8f5b675d8104460921b474a35927f10f39b31  assets/characters/mercy_cloth.gd
340f929dc53b5030f5105d0580ff755358e4ef8224b1c93ae91b970e9a2d4dcc  tests/test_cloth.gd
c115198114b5dcd70f2d18c1e6d8f1421afae0dc13b67834e489ec83e3dcaf37  scripts/level/slice_level.gd
a3d2648b9ca95334927a1e7739a7b9f85b2692a1f1c20956c92b9fbebdc97f75  scripts/level/church_level.gd
f9a7d5096803d260afc95edcb5e7d6a01b30994c54c31f3018d8f0d7ebcc1afd  scripts/debug/prewarm_probe.gd
f68f5f431fa72579de7224c47eb548ade2de89d0d79777399bf08e171e782c0d  assets/characters/elias_drawn/elias_bc.glb
```
