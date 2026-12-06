# Spiritwright: agent TODO

The Shattered Shore, Grandmaster tier and schema-9 progression are implemented. Verify
that an existing workshop can reach the new content through the packaged game.

## Next agent tasks for Steam

- [ ] Carry a pre-Shore workshop into the current Windows build. Use a disposable schema-8
  save taken after the Storm Crown and Continue through `save_schema.gd` into schema 9.
  Compare the team, materials, earned Codex achievements, frame resonance and Shattered
  Shore access before and after a second launch.

- [ ] Verify the first Shattered Shore clear and rematch. From that migrated workshop,
  clear the first accessible shore stage, record its first-clear rewards, then replay and
  reload. Compare the inventory delta with the stage data and confirm the next stage and
  Codex entry survive without a second first-clear payout.

- [ ] Check team-code replays in the packaged game. Export a code for a post-game team,
  import it into a separate disposable profile and run Watch a replay twice. Compare the
  team, seed and battle log and verify watching leaves that profile's campaign rewards
  untouched. Record the Windows build hash and outcome in `docs/DEVELOPMENT.md`.

## Rules that still hold

- The sim decides, the view replays; the same teams and seed give the same
  log. Sound and staging in R2 and P2 read events and change nothing.
- Catalogs hold only implemented effects, validated at startup.
- New saved state goes through `progression.gd` and `save_schema.gd` with a
  schema bump; older saves must still load.
- UI text stays ASCII for the web build.
- Look at captures before calling a visual change done. Files stay under
  800 lines. See `AGENTS.md`.
