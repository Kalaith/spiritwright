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

## Map screen layout pass (now that the screen fits)

The layout is now 1920x1080 on a 1080p screen, but the map screen still
looks like it did at 1280x720: the map is drawn at a fixed 860x560 in the
middle of a much bigger area, and the 410px side panel is one long column of
text. Goal: someone can read the next fight at a glance, the golems look like
the team they are, and Fight! is obviously the button to press. Work in this
order, since each step changes what the next one has room for. Take a
capture at 1920x1080 and at 1280x720 after each step.

1. **Map that reads as a place you can click** (`campaign_map.gd`)
   - [ ] Scale the authored 860x560 layout to fit the space it has
     (`_offset`/`_at` get a uniform scale, clamped to about 1.0-1.6), and
     scale the marker radius, the hit radius in `_place_at`, the name tags
     and the party in step, so nodes grow with the screen.
   - [ ] Make the hit area bigger than the drawn marker: radius plus about
     14px, and clicking a stage's name tag also selects it.
   - [ ] Three states you can tell apart at a glance: cleared is a muted
     green with a check and a dimmer name; open is bright gold with the
     pulse; locked is grey, smaller, with a padlock and faded name, and the
     trails to it are dotted.
   - [ ] The selected stage gets a thick gold ring, a soft glow underneath,
     a raised name banner (a panel behind the text, not a bare tag) and a
     small "Next" pennant when it is the furthest open stage, so the Mossy
     Gate stands out on a new game. The hover ring stays a separate, lighter
     cue.

2. **A side panel in clear sections** (`campaign_screen.gd`; split into
   small builders such as `stage_brief.gd` to keep the file under 800 lines)
   - [ ] Widen the panel at 1920 (about 480-520px; keep 410 at 1280).
   - [ ] Give each section its own panel or header with a divider, in this
     order: Location (name, BOSS/CLEARED badges, flavour text, recommended
     level), Enemy team, Rewards, Challenges (optional), Your team. Drop the
     "listed below the rewards" line under the heading; the section
     header's count replaces it.
   - [ ] Fold the XP sentence into a one-line chip in the Rewards header
     ("+N XP each, Lv L"), with the full sentence in its tooltip.
   - [ ] Keep enemy cards compact: one row each with element colour, level
     and role, with full stats in the tooltip.

3. **Fight! as the main action**
   - [ ] Add a primary variant to `Style.button` (amber/gold fill, dark
     text, bigger font, taller, brighter on hover and focus) and use it only
     for Fight!. The team strip (step 4) sits directly above it in the
     pinned footer.
   - [ ] Laboratory becomes a secondary outline button, smaller, beside or
     under Fight!; it keeps its "core ready!" glow. Remove the duplicate
     Laboratory button from the top bar or the footer, whichever the
     captures show is less needed.
   - [ ] Fight! starts with keyboard/gamepad focus when a stage is chosen
     on the map, so Enter still fights.

4. **The team as portraits** (new `team_strip.gd`, reusing `SpiritPortrait`)
   - [ ] A row of `team_size` slots (1-6) in the footer above Fight!: each
     built golem shows its spirit portrait, an element-coloured border and
     "Lv N"; empty slots are dashed outlines; a slot with a core waiting
     reads "Build" in gold.
   - [ ] Tooltips give the spirit, element, vessel and parts; clicking a
     slot opens the laboratory at that golem.
   - [ ] Replace `_team_line()` and the "a golem core waits" sentence with
     this strip.

5. **Rewards that look like loot** (new `reward_tile.gd`)
   - [ ] One tile per reward: an icon (part drawn with `GolemParts`/
     `GolemArt` at small size, spirit portrait, a core glyph for cores), a
     border by kind or tier, the name, and a one-line effect; the full text
     from `Style.reward_text` goes in the tooltip.
   - [ ] The data has no rarity. Either derive a tier from the stage's
     region or level (no save change), or add a `rarity` field to parts and
     spirits and validate it at startup. Prefer deriving it unless the GDD
     wants rarity to mean something in play.
   - [ ] Cleared stages show "Already earned" tiles greyed out, rather than
     nothing.

6. **Challenges as optional objectives**
   - [ ] Small cards after Rewards under an "Optional" header: a checkbox
     icon (empty / ticked), the challenge name, and the reward as a small
     tile; the rule text and "any win counts" go in the tooltip.
   - [ ] Completed cards turn green and dim; the header shows "1/2".
   - [ ] The codex challenge list can reuse the same card.

7. **Wrap-up**
   - [ ] Check keyboard and gamepad focus order through the new panel
     (map -> team strip -> Laboratory -> Fight!), and that tooltips have a
     keyboard way to see them, or that the same facts are in the Codex.
   - [ ] Run `sim_checks`, update the map and tip captures in
     `docs/verification`, and check the web build in Chrome at both sizes.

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
