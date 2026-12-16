# Spiritwright project guidance

Spiritwright is a 2D, browser-playable Godot game: a PvE, collection-focused auto-battler in which persistent spirits inhabit modular golem vessels. The shared standards at the end of this file apply as well as everything here.

Read before working:

- `docs/GAME_DESIGN.md`: the game design document. Respect its pillars; it is the source of truth for intent.
- `README.md`: the game and how it plays.
- `docs/DEVELOPMENT.md`: how to run, check and publish, the data formats, and the prototype decisions taken for the GDD's open questions.

## Product invariants

- The spirit is the character; the body is replaceable. Any spirit may use any unlocked frame, arms, legs and sigil. Temperament preferences only ever add bonuses; never lock out or penalise a build.
- Element is identity, not class. Do not tie an element to a combat role.
- The rules engine decides battles. `scripts/sim/battle_sim.gd` is deterministic: the same teams and seed give the same event log. All its randomness comes from its own `rng`.
- The battle view only replays the event log. It never changes the outcome.
- No mid-battle player control. Preparation is the gameplay; playback speed, pause and skip are the only battle controls.
- Every outcome must be explainable: each meaningful sim step writes an event with readable text, and the result screen shows what each golem did.
- Defeat never destroys spirits or progress; it still awards XP.
- The part, sigil, trait and status catalogs stay bounded to implemented effects.

## Project engineering

- **Compatibility** renderer (required for the Web export).
- Exports and headless tooling use the standard (non-mono) editor at `C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe`, or `GODOT_EXE`.
- Base resolution 1280×720 with `canvas_items` stretch and `expand` aspect. Layouts must work with mouse and touch; do not rely on hover alone for anything essential.
- UI text is ASCII only: the web build's default font lacks arrows, bullets and similar glyphs.
- Data lives in `data/` (`spirits.json` with the player's spirits, elements and temperaments, `spirits_wild.json`, `parts.json`, `campaign.json` with one `regions/<id>.json` per region, `balance.json`, `crucible.json`, `achievements.json` with achievements derived from records that only grow, by `scripts/core/achievements.gd`, so a store's achievements are only a mapping of its ids) with `schema_version`, validated at startup by `scripts/core/catalog.gd`.
- Combat effects are data-driven (`{"on": "hit", "do": "status", ...}`) rather than bespoke code per spirit.
- `scripts/core/progression.gd` is the single owner of persistent state and validates every change. Saves go to `user://spiritwright_save.json` through the toolkit's `storage/json_save.gd`; what a valid save is and how old saves migrate stay in `scripts/core/save_schema.gd`.
- The shared WebHatchery Godot toolkit (`../godot_toolkit`) is linked in as `res://addons/hatchery/` by `..\godot_toolkit\tools\Link-Toolkit.ps1 -ProjectDir .` (a junction, ignored by Git). Spiritwright uses its JSON and data-rule helpers and `DotTable` (catalog loading and validation, `catalog.num`), `JsonSave`, `Det` (the Crucible's seeded draws), `ScreenSwitcher` (`main.gd`'s screens and Back), `SettingsStore`, `SettingsPanel`, `Display` and `Levels` (`scripts/ui/game_settings.gd`), `Synth` and `Ambience` (`scripts/ui/ambience_beds.gd`), `Shake` (battle screen shake), `ScreenFit` (the 1920x1080 layout, from `main.gd`), and the check and capture runners. The game keeps its own UI style (`scripts/ui/style.gd`) and drawing. Reach for the toolkit before writing new save, data, seeded-pick or screen plumbing; change toolkit code in `../godot_toolkit` under its own AGENTS.md.
- Analytics: the toolkit's `telemetry/signals_client.gd` (see `GODOT_TOOLKIT.md`), started in `scripts/main.gd`'s `_ready`, sends anonymous play stats to Hatchery Signals (`apps/game_analytics`, live at `https://webhatchery.au/game_analytics`, the same endpoint for every build; the source is tagged per build). Config and the build's intake key are in `data/analytics.json`; the key is the one registered for `spiritwright` on the portal's Games page (`https://webhatchery.au/game_analytics/games`); rotating it there means rebuilding with the new key. Campaign progress is reported as once-per-install milestones read from the progression, and `game_completed` when the campaign is finished in play; each Shifting Crucible attempt is a run (`run_started` when the team is locked in, `run_ended` when it is completed, defeated or abandoned), built by `scripts/core/run_report.gd` from spirit and part ids, counts and flags only. It is off headless, under any tools/ script (the capture tours), with `--no-save`/`--no-analytics`, and when the player switches off "Share anonymous play stats" (Settings, Display).

## Project checks

- The checks live in `tools/sim_checks.gd` (on the toolkit's `testing/check_runner.gd`), a headless runner for the data, growth, progression and simulation (`--headless --path . --script res://tools/sim_checks.gd`, `-- --only=<text>` to run some). It prints PASS/FAIL per scenario and exits non-zero on failure. Scenarios are `check_*` methods in `tools/checks/` modules extending `check_module.gd`; each gathers `_check` assertions and ends with `return verdict()`. Add one when a simulation or progression rule lands.
- `tools/analytics_check.gd` checks `data/analytics.json`, the milestone names and Crucible reports from scripted runs (seconds; `-- --endpoint=http://127.0.0.1:<port>/events` also sends a batch to a local server and expects 202; never point it at the live portal).
- `-- --report` on the same command prints a balance report: the win rate of random legal builds for each stage in campaign order. Use it when retuning data.
- `tools/capture.gd` (on the toolkit's `testing/capture_runner.gd`) drives the real game through every screen and saves PNGs flat to `docs/verification/` (needs a window, not `--headless`). Use it alongside running the game to verify visuals.

## Commit voice

Commit lines describe what changed as it is felt in the game: by the spirits, the golems and the player building them.

```
Neris raises a ward whenever she is struck (spirit trait)
```

## Publishing

Publishing (`publish.ps1`, `publish-itch.ps1`) requires separate authorisation. Both are the toolkit's templates; the work lives in `../godot_toolkit/publishing/Publisher.ps1`, and the web build's headers come from its `web.htaccess`. `.\publish.ps1 -BuildOnly` (export only, no deploy) is fine for verification.

## Shared WebHatchery Godot standards

Identical in every WebHatchery Godot project's AGENTS.md; change all together. Project-specific rules go above.

### Working

- Stay inside this project unless the user broadens the task; preserve user changes; never overwrite original art.
- No installing/upgrading Godot, export templates, tools, plugins or GDExtensions without approval; prefer built-in features.

### Code

- Godot **4.7.2** GDScript, statically typed everywhere (variables, parameters, returns). `const X = preload("res://...")`. Tabs, LF, UTF-8, final newline.
- Simulation/rules code never touches the scene tree, `Time`, `OS` or global `randi()`/`randf()`; randomness comes from an owned `RandomNumberGenerator` (same seed, same result). Presentation reads state and sends commands, nothing else.
- Balance and catalogs (upgrades, parts, miracles, blocks, ...) live in JSON under `data/` with stable ids (and `schema_version` where present), validated at startup, holding only implemented effects. Missing or mistyped data fails fast and is reported; never default silently in code.
- Persistent state lives under `user://` with schema validation, staged writes and backup recovery. A failed save never loses progress or spends anything.

### Verification

- No `tests/` directory, frameworks or addons. Any automated checks are headless scripts in `tools/`, kept out of the export.
- Checks don't gate commits. At a major feature or milestone, run all checks (plus `--headless --editor --quit`) and fix findings.
- Headless checks can't verify visuals, audio, input or feel: run the game and look. State plainly what was and wasn't checked.
- Run headless checks with the console executable and `--headless`: in PowerShell `$godot = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'` then `& $godot --headless --path . --script res://tools/sim_checks.gd`; in bash `"/c/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script ...`. Never a bare `godot` (not on PATH) or `powershell -File Run.ps1 -GameArgs ...` from bash: that drops `--headless` and opens a game window the user must close. Output that stops after the Godot banner means a window opened: stop, don't retry the same way.

### Verification images

- Only `docs/verification/` (flat; keep its `.gdignore` and `docs/`'s). Reference art: `docs/reference/` or `docs/art/`.
- Capture via the toolkit's `testing/capture_runner.gd` or `testing/capture_paths.gd` (`CapturePaths.file(label)`); never pass an output directory or write elsewhere (`builds/`, `exports/`, OS temp, `user://`).
- Stable names `<label>.png`: no subfolders, timestamps, run/revision/size suffixes, `-final`/`-fix` variants or backups. Recapturing a screen or state overwrites; new labels only for genuinely new ones.
- One window size and UI scale per game. Look at the image before saying a visual change works.

### Size limits (hard rule)

- **Functions ≤ 400 lines; files ≤ 800 lines** (scripts, scenes, data, docs, catalogs). Check: `git ls-files -co --exclude-standard | grep -E '\.(gd|tscn|json|md)$' | xargs wc -l | sort -n | tail`.
- Split scripts by responsibility before they grow. A change that would cross a limit, or touches something already over, brings it under in the same change: split functions into named helpers; move a cohesive responsibility (HUD, settings wiring, area building, save validation, layout, a catalog section, ...) into its own file the original delegates to or loads. Keep public members other scripts use working.
- **Never shrink by deleting blank lines, joining statements, removing comments, minifying or packing entries onto one line.** Move content; don't squeeze it.

### Commits

- **ALWAYS commit each feature slice and bug fix the moment it works. Mandatory.** One slice per commit; never batch, never leave finished work uncommitted, never end a turn with an uncommitted feature or fix. Don't wait to be asked or offer instead of doing it; a later request ("also tweak X") is a new slice.
- Commit **all pending changes**, including modified, added and deleted files you didn't make: review and preserve them, include them in validation, finish with a clean tree.
- **Before the final reply of any turn that touched files:** run `git status --short`; if it prints anything, commit and rerun until empty. A dirty tree means unfinished; the closing summary says the tree is clean.
- Ignore rules still apply; never force-add ignored files or commit secrets. Don't push or publish unless asked.

Message: one present-tense line, no trailing period, under ~100 characters before the tag, saying what changed **as the player feels it** (for the toolkit, as the games using it feel it), then a plain lowercase tag in parentheses for what it technically is (the system touched, `docs`, `refactor` for structural changes, or a milestone id such as `M25`). Fixes and refactors are still described by effect. Add a body only when the reason isn't obvious.

```
The Lantern Fair opens: be more interesting than the fair (third map)
A prayer at the tree now feeds the god's Favour (shrine favour)
Builders no longer wall themselves into the cottage they are raising (site reservation fix)
No script over 800 lines: split main and the ritual screen (refactor)
Every game's saves now survive a torn write (json save)
Scribes set down the covenant: design and building plan (docs)
```
