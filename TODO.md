# Spiritwright: agent TODO

Updated 17 November 2026. Only outstanding work an agent can do alone belongs
here: bug fixes, required improvements and next steps. This list is a plan,
not a record: what is built is described in the [README](README.md), and
intent in [GAME_DESIGN](docs/GAME_DESIGN.md).

Left out on purpose because they need the owner: playing the shipped build
with sound on, the save-folder and controller decisions, GodotSteam (a
GDExtension needs approval), the store page, capsule art and trailer, the
depot upload, version 1.0.0 at release, and how much of the browser build
stays a free demo.

## Where it stands

The release blockers and the polish list are done: sound and music,
first-run guidance and How to play, Quit, credits and version, the exe's
icon and details, a boot splash, readable and staged battles, a laboratory
that previews each choice, the title's light through the game, defeats that
explain themselves, keyboard and gamepad play, and a balance pass.

Review basis (17 November): `sim_checks` runs 27 scenarios with none failing
and no leaks at exit; the headless editor import is clean; the web build
was played in Chrome (new game, first Ruins stage, reload and Continue) with
a clean console. The sound has been checked for coverage and rate, not
listened to; the boot splash is set but has not been seen.

---

## Map screen follow-ups

The map screen pass is done: the map scales to fill the screen, the next
stage has a glow, a banner and a NEXT flag, the report is in sections with
reward tiles and challenge tick boxes, the team shows as portraits over an
amber Fight!, and a tap opens what an enemy or a reward does.
`tools/capture_map.gd` shoots just the map at 1920x1080 and 1280x720.

- [ ] Play the web build in Chrome at both sizes: the new panel has only
  been seen in desktop captures.
- [ ] The region subtitle runs under the `>` button when it carries a
  Crucible title (see `11_tip_map.png`): let it wrap or move the title.
- [ ] Challenge rewards are still a line of text; make them small reward
  tiles, and reuse the challenge card in the Codex's challenge list.
- [ ] The Crucible's scouting report still uses the long enemy cards; move
  it to the same sections when it is next touched.

---

## Screen fit follow-ups

The screen fit (commit `4a335a1`, now the toolkit's
`settings/screen_fit.gd`) gives a real 1920x1080 layout
on a 1080p screen, one layout unit per pixel between 1280x720 and 1920x1080,
a scaled-up layout past that and a shrunk one below. Reviewed 18 November;
these are the gaps it leaves.

- [ ] Wide layouts leave room unused at 1920x1080 (seen in the 18
  November captures at 1920x1080, 1600x900 and 1280x720; nothing clips at
  any size): How to play's lines run about 1,450px wide (cap the text
  column), the Crucible's gauntlet rows stretch their names and tests to
  opposite edges, the laboratory leaves a wide gap when only one or two
  golems exist, and the settings panel stays 720 tall and scrolls even
  where 1080 has room.
- [ ] At a 1280x720 layout the map's first tip covers the region's count
  line (`11_tip_map` at `--size=1280x720`); place it lower on small layouts.
- [ ] High-density screens are now divided out by the toolkit's fit
  (`DisplayServer.screen_get_scale()`); still look at the web build on a
  scaled display (a 125% or 150% laptop) to see it.

---

## Next steps after release

- [ ] Resonance between a spirit and a vessel it has worn (GDD section 4).
- [ ] More Crucible encounters and finals; a third tier.
- [ ] A sixth region, with its own material and mastery sigil.
- [ ] A battle replay from a stage's seed, shareable as a team code.
- [ ] An achievement catalog in data from the 60 challenges, 5 masteries, 4
  feats and the Crucible milestones, with local unlocks, so a later Steam
  hook-up is only a mapping.

---

## Analytics: anonymous play stats to Hatchery Signals (from one_more_upgrade, 22 Nov 2026)

one_more_upgrade (commits `57848cc` and `19a5af8`) now sends anonymous play
stats to Hatchery Signals, the WebHatchery analytics portal
(`D:\WebHatchery\apps\game_analytics`, live at
`https://webhatchery.au/game_analytics`). The client lives in the toolkit:
`res://addons/hatchery/telemetry/signals_client.gd` (toolkit commit `acd98a2`;
documented under "telemetry" in `godot_toolkit/GODOT_TOOLKIT.md`; the event
contract is `apps/game_analytics/docs/EVENT_CONTRACT.md`). It sends session
start, a heartbeat per minute of active play, session end, once-per-install
milestones and, for run-based games, `run_started` / `run_ended` reports.
Events go out in batches in the background and never block the game. Reports,
milestones and the session end are kept in `user://` until they are delivered.
Every build (editor, local preview, itch, webhatchery.au) sends to the live
portal and tags its source. Reporting is off headless, with `--no-save` or
`--no-analytics`, and when the player turns off "Share anonymous play stats".
Use the toolkit files; do not copy one_more_upgrade's. For a working example,
read one_more_upgrade's `scripts/presentation/main.gd` (search for
`analytics`), `scripts/presentation/settings_flow.gd`,
`scripts/presentation/run_report.gd`, `tools/analytics_check.gd` and the
Analytics line in its `AGENTS.md`.

- [ ] **Register the game (the user's step).** Intake keys come from the
  portal's game registry, not from the game. Ask the user to register the slug
  `spiritwright` on the Hatchery Signals dashboard's Games page
  (`https://webhatchery.au/game_analytics/games`, admin login) and to give you
  the key it shows (`hs-` and 48 hex digits). The page also shows the finished
  `data/analytics.json`. Do not make up a key. A batch with an unregistered or
  wrong key gets HTTP 403 and is dropped; the game is not affected. If the key
  is not available yet, do the other steps with
  `"write_key": "unregistered-spiritwright"` and leave this box unticked.
- [ ] **Config.** Add `data/analytics.json` with the key from the Games page:
  ```json
  {
  	"schema_version": 1,
  	"endpoint": "https://webhatchery.au/game_analytics/api/v1/events",
  	"game": "spiritwright",
  	"write_key": "<the key from the Games page>"
  }
  ```
  The key ships in the build. It identifies the game and is not a secret.
  Check that each preset's `include_filter` in `export_presets.cfg` takes it
  (`data/*.json` or `*.json` already does).
- [ ] **Mount the client.** Start it in `scripts/main.gd`'s `_ready`. The
  pattern:
  ```gdscript
  const SignalsClient = preload("res://addons/hatchery/telemetry/signals_client.gd")
  const SignalsConfig = preload("res://addons/hatchery/telemetry/signals_config.gd")
  var analytics: SignalsClient
  # in _ready, once settings are loaded:
  analytics = SignalsClient.new()
  add_child(analytics)
  analytics.is_playing = func() -> bool: return <in gameplay>
  analytics.start("res://data/analytics.json", SignalsConfig.allowed(),
  		bool(<settings>.value(SignalsClient.SETTING_KEY)), false)  # false: no Steam bridge
  ```
  `is_playing`: true while a battle is playing or the player is building or
  arranging a team; false on the title and settings. The client counts active
  time only while the window has focus and either `is_playing` is true or the
  player gave input in the last 45 s. The session end is sent automatically on
  quit.
- [ ] **Opt-out setting.** Settings are `scripts/ui/game_settings.gd` (extends
  the toolkit's `settings_bundle.gd`; sections Sound, Display, Help). Add
  `SignalsClient.SETTING_KEY: true` to the defaults, a toggle labelled
  `SignalsClient.SETTING_LABEL` ("Share anonymous play stats") in the Display
  section (or the nearest equivalent), and on a change call
  `analytics.set_enabled(bool(<settings>.value(SignalsClient.SETTING_KEY)))`.
  one_more_upgrade does this in `settings_flow.gd` (DEFAULTS, WORDS and
  sections) and in `main.gd`'s setting-changed handler.
- [ ] **Milestones.** Call `analytics.milestone_once("<name>")` at the first
  meaningful progression moments. Names are stable snake_case ids, sent once
  per installation, and each must answer a design question ("do players get
  past X?"). Do not report every action. Suggested: `first_golem_built`,
  `first_battle_won`, `stage_<id>_cleared` for each stage in
  `data/campaign.json`, `region_<id>_reached`, `first_spirit_recruited` and
  `crucible_entered`. Call `analytics.game_completed()` when the campaign is
  finished.
- [ ] **Run reports.** Campaign battles are not runs; use milestones for them.
  If the Crucible (`data/crucible.json`) is a self-contained attempt, report
  each attempt as a run (`outcome`, rounds as `wave`, the team as spirit id =>
  count, parts used) and follow the run-report rules in one_more_upgrade's
  `run_report.gd`; otherwise skip run reports.
- [ ] **Check.** Add `tools/analytics_check.gd` (headless, seconds,
  `extends SceneTree`, prints FAIL lines, exits 1). It must check that
  `SignalsConfig.read("res://data/analytics.json", errors)` gives no errors,
  that every milestone name the game uses is snake_case, and, if the game
  sends run reports, that reports built from scripted play pass
  `ReportRules.problems()` (`addons/hatchery/telemetry/report_rules.gd`) and
  survive `JsonIo.whole_numbers(JsonIo.from_bytes(JsonIo.bytes(...)))` with
  their counts still ints. Copy the optional
  `-- --endpoint=http://127.0.0.1:<port>/events` path from one_more_upgrade's
  check, which sends one real batch to a local server and expects 202. Never
  point it at the live portal. Also run the project's parse check and
  `--headless --editor --path . --quit`.
- [ ] **Docs.** Add an Analytics line to `AGENTS.md`, modelled on
  one_more_upgrade's: the client and where it starts, `data/analytics.json`
  and that its key comes from the portal's Games page, what the reports hold
  (ids, counts and flags only, never free text), when reporting is off, and
  the check command. Add the check to the checks list. Capture the settings
  screen with the new toggle and look at it.

## Rules that still hold

- The sim decides, the view replays; the same teams and seed give the same
  log. Sound and staging in R2 and P2 read events and change nothing.
- Catalogs hold only implemented effects, validated at startup.
- New saved state goes through `progression.gd` and `save_schema.gd` with a
  schema bump; older saves must still load.
- UI text stays ASCII for the web build.
- Look at captures before calling a visual change done. Files stay under
  800 lines. See `AGENTS.md`.
