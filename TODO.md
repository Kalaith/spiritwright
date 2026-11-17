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

## Follow-ups

- [ ] **Sound synthesis on the web.** The web export is single-threaded, so
  the worker tasks in `game_audio.gd` run on the main thread: the cues and
  title theme (about 1.5 s) and then the map and battle songs (about 1.3 s)
  each stall a frame on the title. Render them a few notes per frame there
  (`music_tracks.gd`'s `Render.step` already allows it) when
  `OS.has_feature("threads")` is false.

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
