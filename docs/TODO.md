# Spiritwright: agent TODO

Updated 16 November 2026. Only outstanding work an agent can do alone belongs
here: bug fixes, required improvements and next steps. This list is a plan,
not a record: what is built is described in the [README](../README.md), and
intent in [GAME_DESIGN](GAME_DESIGN.md).

Left out on purpose because they need the owner: playing the shipped build
with sound on, the save-folder and controller decisions, GodotSteam (a
GDExtension needs approval), the store page, capsule art and trailer, the
depot upload, version 1.0.0 at release, and how much of the browser build
stays a free demo.

## Where it stands

The content is there: 28 spirits with portraits and journals, 4 frames, 11
arms, 6 legs, 16 sigils, 8 materials, five regions and 30 stages, 60
challenges, masteries, feats, New Game+, the Crucible with two tiers, the
Codex, settings, ambience and safe saves. What separates it from a store
build is feel and first contact: it is nearly silent, it explains nothing
to a new player, and it is mouse-only.

Review basis (16 November): `sim_checks` ran 23 scenarios and 1 still fails
(R1); the headless editor import is clean. Nothing has been built since the
10 November review, so every item below is as it was then. Nothing was
looked at, heard or played today.

Order of work: R (blocks a store build), then P (the polish players will
feel).

---

## R. Release blockers

- [ ] **R1. One check fails, and it hides the balance report.**
  `check_every_place_has_a_bed` requires every ambience layer under
  -10 dB, but the beds were made louder on purpose (e07e64b; they now sit
  between -16 and 0 dB in `ambience_beds.gd`). Bring the check in line
  with the intended levels. While it fails, `-- --report` prints no
  report, so run the report afterwards and note the stage win rates here.
  The run also leaks 9 ObjectDB instances and 2 resources at exit; find
  what holds them (a settings store held its file in The Last Hearth).
- [ ] **R2. Sound effects and music.** The only audio is the background bed
  of each place. Battles, menus and rewards make no sound. Add, with the
  toolkit's `audio/synth.gd` and `audio/voice_pool.gd`: hits by attack
  kind, a heavy blow, a golem falling, each status landing (Burn, Soaked,
  Ward, Stun), a trait or sigil trigger, heals, victory and defeat stings,
  button and dropdown clicks, a reward unlock, a spirit joining, an
  awakening. Rate-limit them so 4x speed stays clean. Then a music layer
  for the title, map and battle, and separate effects and music sliders in
  `game_settings.gd`. The battle view only replays the event log, so each
  event kind maps to a sound; add a check that none is unmapped.
- [ ] **R3. First-run guidance.** There is no tutorial or help. A new player
  lands on a map, then on a laboratory with five dropdowns and a column
  of rules text. Add: a guided first visit (one prompt each for the map,
  the laboratory's spirit and part choices, the formation, and the battle
  controls), tips seen once and kept in the save or settings, and a How
  to play page from the title and map covering rows and lanes, aiming,
  statuses, temperaments and reactions.
- [ ] **R4. Desktop basics on the title.** No Quit button, no credits, no
  version. Add Quit on desktop builds, a Credits page with the Godot and
  third-party licence text (required in a shipped build), and a
  `config/version` shown on the title.
- [ ] **R5. Icon and boot splash.** The Windows preset has
  `application/modify_resources=false`, so the exe carries Godot's icon
  and no product details. Set the preset's icon from `assets/icon.svg`,
  company, product, version and copyright, and add a boot splash from the
  title art in place of the engine default.

## P. Polish players will feel

In priority order.

- [ ] **P1. Battle readability.** In `04_battle_1` three floaters ("BURN",
  "RESIST", "BURN") print over each other above one golem. In the 6v6
  `26_crucible_battle` a lane's name plate and health bar sit on top of
  the golem in the lane above. Stagger or queue floaters per golem, and
  give plates their own space or fade the ones not acting.
- [ ] **P2. Battle staging.** A 1v1 opens on two small golems in a wide empty
  field. Frame the camera on the cells in use, and add hit reactions
  beyond shake: a lunge on attack, a flinch on hurt, a clear fall. The
  first fight is the first impression and the first store screenshot.
- [ ] **P3. Laboratory first read.** Each golem card runs past the bottom of
  the screen at 1280x720 (`03`, `08`, `16`), and changing a part shows
  nothing until it is chosen. Show the stat change beside each dropdown
  option or on hover and focus, shorten the always-visible rules text to
  the build's headline lines with the rest on demand, and let golems be
  named after their spirit instead of "Golem 1".
- [ ] **P4. Title and game match.** The painted title and spirit portraits
  set a richer tone than the flat procedural golems and dark panels that
  follow. Carry the title's palette and light into the map, laboratory
  and battle backdrops (warm rim light, vignette, textured panels) so
  the step from title to play is smaller.
- [ ] **P5. Defeat teaches.** The result screen lists damage, healing and
  triggers. On a loss, add one or two lines on why (who fell first, what
  did the most damage to the team, a status that was never answered) and
  point at the scouting report.
- [ ] **P6. Keyboard and controller.** The title says "Mouse or touch to
  play". Only the battle, result and Codex handle keys. Add focus
  navigation on every screen with the toolkit's `ui/focus.gd`, and pad
  bindings with `input/pad_bindings.gd`; check 1280x800 for the Deck by
  capture.
- [ ] **P7. Balance from the reports, after R1.** Read the campaign and
  Crucible reports and change numbers only where a stage's win rate for
  random legal builds is far out of line with its neighbours.
- [ ] **P8. Tidy the docs.** The README's first line points at
  `Spiritwright_Game_Design.md` (now `docs/GAME_DESIGN.md`) and calls the
  build a vertical slice. `data/spirits.json` is 744 lines (limit 800):
  split it before adding a spirit. Recapture `docs/verification/` after
  P1-P4.
- [ ] **P9. Browser pass.** `.\publish.ps1 -BuildOnly`, serve the web build
  locally and, in Chrome, play the first Ruins stage, quit and Continue;
  check the console and that every string is ASCII.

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
