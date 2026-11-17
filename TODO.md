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
  Crucible title (see `37_tip_map.png`): let it wrap or move the title.
- [ ] Challenge rewards are still a line of text; make them small reward
  tiles, and reuse the challenge card in the Codex's challenge list.
- [ ] The Crucible's scouting report still uses the long enemy cards; move
  it to the same sections when it is next touched.

---

## Screen fit follow-ups

`scripts/ui/screen_fit.gd` (commit `4a335a1`) gives a real 1920x1080 layout
on a 1080p screen, one layout unit per pixel between 1280x720 and 1920x1080,
a scaled-up layout past that and a shrunk one below. Reviewed 18 November;
these are the gaps it leaves.

- [ ] `campaign_screen.gd` decides `wide` (side panel 500 vs 410, portraits
  66 vs 52) once, when the screen is built. Toggling full screen or resizing
  the window keeps the old widths until the screen is rebuilt. Follow
  `resized` the way `crucible_screen.gd` already does.
- [ ] Only the map has been captured at 1920x1080. Shoot the title,
  laboratory, battle, codex, crucible, result, settings and How to play at
  1920x1080, 1600x900 and 1280x720 (`tools/capture.gd` covers only 1280x720
  and the Deck's 1280x800), look for panels left skinny in the middle of a
  wide layout, and keep the captures in `docs/verification/`.
- [ ] `tips.gd` `place()` falls back to a 1280x720 area when its host has no
  size yet; use `get_viewport_rect().size` so an early tip lands right on a
  1920 layout.
- [ ] With no window override, a windowed start asks for a 1920x1080
  window, which on a 1080p monitor runs under the taskbar and off the top.
  Check it on Windows, and set an override (1600x900, as bound_god and
  dreamspire do) or start maximized if it overflows.
- [ ] High-density screens: the fit reads `window.size` in physical pixels
  and ignores `DisplayServer.screen_get_scale()`, so a 150% laptop or a
  high-DPI browser tab can get small text. moonlit_burrow already divides
  by it; check the web build on a scaled display and fold it in if needed.
- [ ] Switch to the toolkit's `settings/screen_fit.gd` (toolkit commit
  `8e74080`) and delete `scripts/ui/screen_fit.gd`: `main.gd` preloads
  `res://addons/hatchery/settings/screen_fit.gd` instead, which also fixes
  the high-density item above, and `campaign_screen.gd` can use
  `ScreenFit.is_wide(self)` for its 1700 threshold.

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

## Rules that still hold

- The sim decides, the view replays; the same teams and seed give the same
  log. Sound and staging in R2 and P2 read events and change nothing.
- Catalogs hold only implemented effects, validated at startup.
- New saved state goes through `progression.gd` and `save_schema.gd` with a
  schema bump; older saves must still load.
- UI text stays ASCII for the web build.
- Look at captures before calling a visual change done. Files stay under
  800 lines. See `AGENTS.md`.
