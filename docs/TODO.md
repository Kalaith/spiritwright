# Spiritwright: before the Steam release

Written 10 November 2026 after a fresh review. This list is a plan, not a
record: what is built is described in the [README](../README.md), and
intent in [GAME_DESIGN](GAME_DESIGN.md).

## Where it stands

The content is there: 28 spirits with portraits and journals, 4 frames, 11
arms, 6 legs, 16 sigils, 8 materials, five regions and 30 stages, 60
challenges, masteries, feats, New Game+, the Crucible with two tiers, the
Codex, settings, ambience and safe saves. What separates it from a store
build is feel and first contact: it is nearly silent, it explains nothing
to a new player, and it is mouse-only.

Review basis: `sim_checks.gd` ran 23 scenarios, 22 passed (see R1); the
headless editor import is clean; no file is near the 800-line limit.
Captures of the title, map, laboratory, battles, result, Codex and
Crucible were inspected. Not done in this review: the balance report (R1
stops it printing), hearing the ambience, playing the exported build, a
browser run.

Order of work: R (blocks a store build), then P (the polish players will
feel), then S (Steam itself, which can run alongside P).

---

## R. Release blockers

- **R1. One check fails, and it hides the balance report.**
  `check_every_place_has_a_bed` requires every ambience layer under
  -10 dB, but the beds were made louder on purpose (e07e64b; they now sit
  between -16 and 0 dB in `ambience_beds.gd`). Bring the check in line
  with the intended levels. While it fails, `-- --report` prints no
  report, so run the report afterwards and note the stage win rates here.
- **R2. Sound effects and music.** The only audio is the background bed
  of each place. Battles, menus and rewards make no sound. Add, with the
  toolkit's `audio/synth.gd` and `audio/voice_pool.gd`: hits by attack
  kind, a heavy blow, a golem falling, each status landing (Burn, Soaked,
  Ward, Stun), a trait or sigil trigger, heals, victory and defeat stings,
  button and dropdown clicks, a reward unlock, a spirit joining, an
  awakening. Rate-limit them so 4x speed stays clean. Then a music layer
  for the title, map and battle, and separate effects and music sliders in
  `game_settings.gd`. The battle view only replays the event log, so each
  event kind maps to a sound; add a check that none is unmapped.
- **R3. First-run guidance.** There is no tutorial or help. A new player
  lands on a map, then on a laboratory with five dropdowns and a column
  of rules text. Add: a guided first visit (one prompt each for the map,
  the laboratory's spirit and part choices, the formation, and the battle
  controls), tips seen once and kept in the save or settings, and a How
  to play page from the title and map covering rows and lanes, aiming,
  statuses, temperaments and reactions.
- **R4. Desktop basics on the title.** No Quit button, no credits, no
  version. Add Quit on desktop builds, a Credits page with the Godot and
  third-party licence text (required in a shipped build), and a
  `config/version` shown on the title.
- **R5. Icon and boot splash.** The Windows preset has
  `application/modify_resources=false`, so the exe carries Godot's icon
  and no product details. Confirm `assets/icon.svg` is the final mark, set
  the preset's icon, company, product, version and copyright, and add a
  boot splash from the title art in place of the engine default.
- **R6. Play the shipped build.** One sitting on the exported Windows exe
  with sound on: a new game through the Ruins boss, a core spent, a
  challenge met, quit and Continue. A second from a late save: a region
  boss, New Game+ and a Crucible run. Use `tools/make_endgame_save.gd`
  for the late save. Record what was and was not checked.

## P. Polish players will feel

In priority order.

- **P1. Battle readability.** In `04_battle_1` three floaters ("BURN",
  "RESIST", "BURN") print over each other above one golem. In the 6v6
  `26_crucible_battle` a lane's name plate and health bar sit on top of
  the golem in the lane above. Stagger or queue floaters per golem, and
  give plates their own space or fade the ones not acting.
- **P2. Battle staging.** A 1v1 opens on two small golems in a wide empty
  field. Frame the camera on the cells in use, and add hit reactions
  beyond shake: a lunge on attack, a flinch on hurt, a clear fall. The
  first fight is the first impression and the first store screenshot.
- **P3. Laboratory first read.** Each golem card runs past the bottom of
  the screen at 1280x720 (`03`, `08`, `16`), and changing a part shows
  nothing until it is chosen. Show the stat change beside each dropdown
  option or on hover and focus, shorten the always-visible rules text to
  the build's headline lines with the rest on demand, and let golems be
  named after their spirit instead of "Golem 1".
- **P4. Title and game match.** The painted title and spirit portraits
  set a richer tone than the flat procedural golems and dark panels that
  follow. Carry the title's palette and light into the map, laboratory
  and battle backdrops (warm rim light, vignette, textured panels) so
  the step from title to play is smaller.
- **P5. Defeat teaches.** The result screen lists damage, healing and
  triggers. On a loss, add one or two lines on why (who fell first, what
  did the most damage to the team, a status that was never answered) and
  point at the scouting report.
- **P6. Keyboard and controller.** The title says "Mouse or touch to
  play". Only the battle, result and Codex handle keys. Add focus
  navigation on every screen with the toolkit's `ui/focus.gd`, and pad
  bindings with `input/pad_bindings.gd`. See S2.
- **P7. Balance pass after R1.** Read the campaign and Crucible reports,
  then play the first two regions by hand for pacing. Playtests have been
  positive, so change numbers only where the report and play agree.
- **P8. Tidy the docs.** The README's first line points at
  `Spiritwright_Game_Design.md` (now `docs/GAME_DESIGN.md`) and calls the
  build a vertical slice. Recapture `docs/verification/` after P1-P4.

## S. Steam

- **S1. Decide the save folder before anyone has a Steam save.** The save
  and settings live in Godot's default `user://` folder. Either keep it
  or set a custom user dir now; moving it after launch orphans saves.
  Steam Auto-Cloud can then sync `spiritwright_save.json` and
  `settings.json` from that folder without any SDK in the game.
- **S2. Controller and Steam Deck.** Decide between mouse-and-keyboard
  only and full pad support (P6). The 75-125% interface size already
  helps on a small screen; check 1280x800 and touch on the Deck.
- **S3. Steamworks integration (optional at launch).** Steam does not
  require the SDK. Achievements need GodotSteam, a GDExtension, which
  needs approval under AGENTS.md first. The 60 challenges, 5 masteries, 4
  feats and the Crucible milestones are a ready-made achievement list.
- **S4. Store page.** Capsule art in Steam's sizes, 1920x1080 screenshots
  (a 6v6 battle after P1-P2, the laboratory, a region map, the Codex, the
  Crucible), a short trailer, the description, and the content survey
  including the AI-generated title art and spirit portraits. The page
  must be public as Coming Soon before release, so start it first. The
  Promoter capture flow in the README can stage the footage.
- **S5. Upload path.** `publish.json` targets web, Windows and itch only.
  A Steam depot upload belongs in `../godot_toolkit/publishing` under its
  own AGENTS.md, or is done by hand for the first build.
- **S6. Version 1.0.0** in `project.godot` and the preset at release.
- **S7. Keep the browser build as the demo.** The web export already
  works as a free taste; decide how much of it (the Ruins, or the Ruins
  and the Fen) stays public once the game is sold.

---

## After release

- Resonance between a spirit and a vessel it has worn (GDD section 4).
- More Crucible encounters and finals; a third tier.
- A sixth region, with its own material and mastery sigil.
- A battle replay from a stage's seed, shareable as a team code.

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
