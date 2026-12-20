# Spiritwright project notes

Reference moved out of `AGENTS.md`. Where the two disagree, `AGENTS.md` wins.

Spiritwright is a 2D, browser-playable Godot game: a PvE, collection-focused auto-battler in which persistent spirits inhabit modular golem vessels.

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
- Base resolution 1920x1080 with `canvas_items` stretch and `expand` aspect. Layouts must work with mouse and touch; do not rely on hover alone for anything essential.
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
