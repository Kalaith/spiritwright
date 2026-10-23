# Spiritwright project guidance

Spiritwright is a 2D, browser-playable Godot game: a PvE, collection-focused auto-battler in which persistent spirits inhabit modular golem vessels. The shared standards at the end of this file apply as well as everything here.

Read before working:

- `docs/GAME_DESIGN.md`: the game design document. Respect its pillars; it is the source of truth for intent.
- `README.md`: how to run, check and publish, and the prototype decisions taken for the GDD's open questions.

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
- Data lives in `data/` (`spirits.json`, `parts.json`, `campaign.json` with one `regions/<id>.json` per region, `balance.json`, `crucible.json`) with `schema_version`, validated at startup by `scripts/core/catalog.gd`.
- Combat effects are data-driven (`{"on": "hit", "do": "status", ...}`) rather than bespoke code per spirit.
- `scripts/core/progression.gd` is the single owner of persistent state and validates every change. Saves go to `user://spiritwright_save.json` through the toolkit's `storage/json_save.gd`; what a valid save is and how old saves migrate stay in `scripts/core/save_schema.gd`.
- The shared WebHatchery Godot toolkit (`../godot_toolkit`) is linked in as `res://addons/hatchery/` by `..\godot_toolkit\tools\Link-Toolkit.ps1 -ProjectDir .` (a junction, ignored by Git). Spiritwright uses its JSON and data-rule helpers and `DotTable` (catalog loading and validation, `catalog.num`), `JsonSave`, `Det` (the Crucible's seeded draws), `ScreenSwitcher` (`main.gd`'s screens and Back), `SettingsStore`, `SettingsPanel`, `Display` and `Levels` (`scripts/ui/game_settings.gd`), `Synth` and `Ambience` (`scripts/ui/ambience_beds.gd`), `Shake` (battle screen shake), and the check and capture runners. The game keeps its own UI style (`scripts/ui/style.gd`) and drawing. Reach for the toolkit before writing new save, data, seeded-pick or screen plumbing; change toolkit code in `../godot_toolkit` under its own AGENTS.md.

## Project checks

- The checks live in `tools/sim_checks.gd` (on the toolkit's `testing/check_runner.gd`), a headless runner for the data, growth, progression and simulation (`--headless --path . --script res://tools/sim_checks.gd`, `-- --only=<text>` to run some). It prints PASS/FAIL per scenario and exits non-zero on failure. Scenarios are `check_*` methods in `tools/checks/` modules extending `check_module.gd`; each gathers `_check` assertions and ends with `return verdict()`. Add one when a simulation or progression rule lands.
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

This section is identical in the AGENTS.md of every WebHatchery Godot project (`auto_resolved`, `azure_dreams`, `bound_god`, `personal_best`, `small_following`, `spiritwright`, `godot_toolkit`). Change it in all seven together; project-specific rules go in the sections above.

### Working

- Work only inside this project unless the user explicitly broadens the task. Preserve any user changes.
- Do not install or upgrade Godot, export templates, tools, plugins or GDExtensions without approval. Prefer built-in engine features.
- Do not overwrite original art.

### Code

- Godot **4.7.2** GDScript. The renderer is set per project (see above).
- Static typing everywhere: variables, parameters and return types.
- Load dependencies with `const X = preload("res://...")`.
- Tabs, LF, UTF-8, final newline (`.editorconfig`).
- Split scripts by responsibility before they grow. Size limits are below.
- Simulation and rules code never touches the scene tree, `Time`, `OS` or the global `randi()`/`randf()`. All randomness comes from an owned `RandomNumberGenerator`, so the same seed gives the same result. Presentation reads that state and sends commands; it never changes it any other way.
- Balance numbers and catalogs live in JSON under `data/` with stable ids (and `schema_version` where a catalog has one), validated at startup. Missing or mistyped data fails fast: report it, never silently default in code.
- Keep every catalog (upgrades, parts, miracles, blocks and so on) bounded to implemented effects. Do not add entries the code does not support.
- Persistent state lives under `user://` with schema validation, staged writes and backup recovery. A failed save must never lose progress or spend anything.

### Verification

- Do not create a `tests/` directory, test frameworks or test addons. Automated checks, where a project has them, are headless scripts in `tools/`, kept out of the exported game.
- Checks do not gate commits. Run the full set (the project's checks, if any, and a parse/import check with `--headless --editor --quit`) when a major feature or milestone is finished, and fix what they find before calling it done.
- Headless checks do not verify visuals, audio, input or feel. Verify anything visual by running the game (`Run.ps1`) and looking at it.
- Say plainly what was and was not checked.

### Verification images

- There is one folder for verification images: `docs/verification/`, flat. It holds a `.gdignore` (so does `docs/`); keep both. Reference art goes in `docs/reference/` or `docs/art/`, never here.
- Take screenshots through the toolkit's capture runner (`testing/capture_runner.gd`) or `testing/capture_paths.gd` (`CapturePaths.file(label)`). Do not pass an output directory or write captures anywhere else (`builds/`, `exports/`, OS temp, `user://`).
- Names are stable `<label>.png`: no subfolders, timestamps, run or revision suffixes, size suffixes, `-final`/`-fix` variants or backup copies. A new capture of the same screen or state overwrites its file; add a label only for a genuinely new screen or state.
- Capture at one window size and one UI scale per game, and look at the image before saying a visual change works.

### Size limits (hard rule)

- **No function may exceed 400 lines.**
- **No file may exceed 800 lines**: scripts, scenes, data, docs and text catalogs. Check with `git ls-files -co --exclude-standard | grep -E '\.(gd|tscn|json|md)$' | xargs wc -l | sort -n | tail`.
- When a change would push a function or file past its limit, or one is already over, **bring it below the limit in the same change**. Split a long function into well-named helpers; shrink a file by moving a cohesive responsibility (HUD, settings wiring, area building, save validation, layout, a catalog section and so on) into its own file and having the original delegate to or load it.
- **Never shrink a function or file by deleting blank lines, joining statements, removing comments, minifying or packing several entries onto one line.** Blank lines between functions and the existing comment density stay as they are. Line count comes down by moving content, not by squeezing it.
- Keep public members that other scripts use working, either in place or through a delegating function.

### Commits

- Commit early and often: after every complete, working step (a system, a fix, a data pass), not at the end of a milestone. Commits do not wait on checks (see Verification).
- Commit **all pending project changes**, including modified, added and deleted files you did not make yourself. Do not leave user changes or another agent's changes uncommitted because you did not touch them: review and preserve their contents, include them in the validation, and finish with a clean working tree.
- Existing ignore rules still apply to generated files, local tooling and credentials. Never force-add ignored files or commit secrets.
- Do not push or publish unless the user asks.

Message style: one line describing what changed **as it is felt by the player** (for the toolkit, by the games that use it), then a short plain tag in parentheses saying what it is technically.

```
Neris raises a ward whenever she is struck (spirit trait)
A prayer at the tree now feeds the god's Favour (shrine favour)
The Lantern Fair opens: be more interesting than the fair (third map)
Every game's saves now survive a torn write (json save)
Scribes set down the covenant: design and building plan (docs)
```

- Present tense, no trailing period, under ~100 characters before the tag where possible.
- Fixes and refactors are still described by their effect: `Builders no longer wall themselves into the cottage they are raising (site reservation fix)`, `No script over 800 lines: split main and the ritual screen (refactor)`.
- Tags are lowercase and plain: the system touched, `docs`, `refactor`, or a milestone id such as `M25`.
- Add a body only when the reason is not obvious from the line.
