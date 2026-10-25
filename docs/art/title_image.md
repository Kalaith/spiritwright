# Title image

Generated with the built-in imagegen tool on 26 October 2026. The Alchemy Tower
example supplied by the owner informed the level of painterly detail; each scene
was composed for this game's setting and live menu. Text remains native Godot UI.

Asset: `assets/art/ui/title_screen.png`. Original artwork remains preserved.

## Generation prompt

Use case: stylized-concept. Original premium hand-painted fantasy title background for Spiritwright, wide 16:9 1920x1080. An ancient overgrown stone workshop opening into mossy ruins and a sunlit forest. On RIGHT half a workbench with interchangeable golem arms and sigils, behind it three original modular golem vessels: a lean wooden strider with ember-orange spirit core and hammer arm, a broad stone guardian with shield arm and blue water core, and a slender crystalline conduit with pale green wind core and cannon-like forearm. Spirits are small expressive lights inside the vessels, replaceable bodies clearly assembled by craft, no human army. Material textures visibly different: charred grain, carved stone, faceted crystal, copper joining bands. Intricate tools, glowing core cradle, roots through old masonry. Warm workshop lamplight and cool teal forest, magical craftsmanship, richly detailed painterly cinematic fantasy cover. LEFT 42 percent quiet dark shadowed workshop wall and ivy suitable for live title/menu, main vessels and story on right. No text, writing, letters, logos, UI, watermark or border. Save image locally and return path.

## Integration and verification

- The title uses this project-local image with aspect-preserving cover scaling.
- Text, focus, settings, saves and start actions remain native Godot UI.
- Godot 4.7.2 headless editor import completed successfully.
- Silent automated windowed capture ran on the OpenGL Compatibility renderer;
  the rendered title was visually inspected at one fixed size.
- Capture: `docs/verification/01_title.png`. Reproduce with
  `Godot --path . --audio-driver Dummy --script res://tools/capture_title.gd`.
- `-- --details` also captures `title_new_game.png`; the expanded creator or
  save-replacement confirmation was inspected without starting over or saving.
- Capture exited with code 0 and reported ObjectDB/resource cleanup warnings
  during shutdown. These remain unresolved; title rendering succeeded.
- No gameplay simulation suite, export, browser/touch pass or human playtest
  was run for this title-art change. Nothing was pushed or published.
