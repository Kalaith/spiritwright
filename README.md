# Spiritwright

**Collect spirits. Build them bodies. Prove your theory in battle.**

Spiritwright is a 2D auto-battler about collecting and building. You are a spiritwright: you build golem vessels so that spirits, which have no bodies of their own, can fight. Each spirit has its own personality, element and way of growing. Its body is a workshop decision. You can rebuild it before any fight.

You prepare the team and the battle plays itself. Pick your spirits, build their golems from frames, arms, legs and sigils, place up to six of them on a 3x2 board and press Fight. The battle is decided entirely by what you built, and every blow, status and trigger is shown as it happens.

It plays in the browser and on Windows, with mouse, touch, keyboard or gamepad.

![The campaign map](docs/verification/02_map.png)

## How a turn of play goes

1. **Choose a stage** on the illustrated campaign map. The scouting report shows the enemy team, where each enemy stands, its level and parts, the rewards and the stage's challenges.
2. **Go to the Golem Laboratory.** Put a spirit in each golem and pick its frame, arms, legs, body material and sigil. Before you choose a part, the laboratory shows what it would change.
3. **Arrange the formation.** There are three lanes and two rows. Front-row golems take the hits and back-row golems shoot over them. A golem's arms decide which row it can reach.
4. **Watch the fight.** Golems act when their initiative gauges fill. You can pause, speed up to 4x or skip, but you cannot step in.
5. **Read the result.** It shows who did what, the XP earned, any parts and spirits unlocked, and the challenges you met. A loss tells you what went wrong: who fell first, which enemy did the most damage and which status you had no answer to.

Losing never costs you a spirit or any progress, and it still gives XP.

![The Golem Laboratory](docs/verification/03_laboratory.png)

## Spirits

The **spirit is the character**; the body is replaceable. There are **28 spirits to collect**. Each has its own base stats, growth rates, a trait and a temperament. Growth is smoothed rather than rolled, so no spirit comes out unlucky.

- **Seven elements:** Fire, Water, Earth, Wind, Lightning, Nature and the strange Echo. An element is a spirit's identity, not its job. A Water spirit can be a fortress and a Fire spirit can be a healer.
- **Temperaments** make some builds better without ruling any out. A Brash spirit fights harder in a close-range body, and a Calm one is steadier built to guard others. A Stubborn spirit likes a heavy body that will not budge, and a Patient one prefers the back row. A Curious spirit wants a frame it did not use last time, a Loyal one wants to fight beside last battle's allies, and a Restless one wants a different build every fight.
- **Awakenings:** at level 5 every spirit grows a second trait, such as Pyra's Wildfire, Neris's Floodwall or Odo's Rumble.
- **Resonance:** after five battles in one frame, a spirit wakes that frame's hidden effect whenever it wears it again.
- **Resting spirits learn by watching.** Spirits on the bench earn half XP, so anyone you recruit can join the team without grinding.

You start with Pyra (Fire, Brash), Neris (Water, Calm) and Odo (Earth, Stubborn). About 60% of the rest join simply by playing. Around 30% are won by meeting stage challenges, and the last 10% need extreme feats. Every wild spirit you face can be recruited.

The **Codex** has a Journal page for each spirit, with its portrait, story, stats, growth and the parts its temperament and element favour. A spirit you have not found yet appears as a silhouette with a hint about where to find it.

## Building golems

Unlocked parts are blueprints, so any number of golems can use them, and rebuilding costs nothing. Every part changes how a golem behaves, not just its numbers.

- **4 frames:** Bulwark, Strider, Conduit and Colossus.
- **11 arms** set how a golem attacks. Hammers hit hard but slowly. Shields step in front of blows aimed at the back row. A Pike pierces armour, a Chain Flail splashes onto neighbours and Twin Blades strike twice. A Reaper Scythe finishes off wounded foes, and a Lantern heals as it hits.
- **6 legs** set speed and position. Spider Legs hunt the weakest enemy anywhere, and Tower Legs brace the front row. Stilts reward the back row, and Crawler Treads shrug off statuses.
- **16 sigils** are one-slot tricks: burning, lifesteal, thorns, war drums, cleansing charms, and a Phoenix Ember that brings a golem back once a battle.
- **9 body materials:** Stone, Wood, Ice, Crystal, Bogwood, Bronze, Obsidian, Fulgurite and Tidepearl. Each shifts the golem's stats and changes how it looks. Some react with the spirit's element. Fire in Wood becomes **Kindling**: huge damage, almost no defence, and it singes attackers. Water in Ice becomes a **Glacier**, Lightning in Bronze a **Live Wire** and Earth in Obsidian **Basalt**. Echo, the odd element out, reacts a little with every material. There are 24 reactions to find.

## Battles

Each side has up to six golems on a 3x2 board. Most attacks aim at a row and strike the enemy in the nearest lane. A hammer can't reach the back row while anyone stands in front of it, but a bow can. Statuses decide many fights:

- **Burn** deals damage over time. **Soaked** puts out Burn and slows the golem, which then takes extra magic damage.
- **Ward** shields, **Regen** heals and **Taunt** draws attacks.
- **Stun** skips a turn, **Weaken** cuts the damage a golem deals and **Expose** raises the damage it takes.

Battles are deterministic: the same teams on the same stage always fight the same battle. If you lose, change the build, not your luck.

![A battle](docs/verification/04_battle.png)

## The campaign

**Six regions and 36 stages**, each region with its own map, landmarks, wild spirits and boss:

| Region | Levels | Boss |
| --- | --- | --- |
| Ancient Ruins | 1-5 | the Root Warden |
| Glimmer Fen | 5-9 | the Fen Mother |
| Ember Steppe | 7-13 | the Kiln Tyrant |
| Frostspine Pass | 13-17 | the Crag Sovereign |
| Storm Crown | 16-20 | the Storm Sovereign |
| Shattered Shore (post-game) | 18-23 | the Drowned Throne |

You begin with **a single golem**: Pyra in a body of kindling. Golem cores found along the way let the laboratory build more, and the team grows to six by the Frostspine. Enemy teams grow with yours.

### Goals beyond winning

- **Challenges:** every stage has two, such as "no golem falls", "only Fire spirits" or "win with three golems or fewer". You can meet them on any win, and they stay met.
- **Region mastery:** meet every challenge in a region to earn its unique sigil, such as the Warden's Seal, the Kiln Heart or the Tempest Eye.
- **Feats** apply to a whole playthrough. *Skeleton Crew* means never fielding more than three golems. *Unbroken* means never losing a single golem.
- **30 achievements**, all tracked in the Codex.

### After the Storm Crown

- **New Game+:** play the campaign again with every wild spirit 15 levels stronger, keeping all your spirits, parts and golems.
- **The Shattered Shore:** a post-game region of tide caves with its own material and boss sigil.
- **The Shifting Crucible:** a boss gauntlet that locks your team in place. Every golem on both sides fights at a fixed level, so only the team's composition matters. Each encounter tests something different, such as Sustain, Defence, Status, Speed or Attrition. One loss ends the run. The **Classic Royale** has a fixed order. The **Shifting Royale** draws its encounters, their variants and the final from a seed. There are three tiers (Adept, Master and Grandmaster), and finishing them earns a new spirit, titles and cosmetic vessel finishes.

## Sharing teams

Every result gives a **team code**. Paste it into *Watch a replay* on the title screen to see that exact battle again. Replays change nothing in your save.

## Also in the game

- How to play and first-run tips, each shown once and easy to skip.
- Synthesised music, sound effects and an ambient soundscape for each region. There are no audio files: all of it is generated when the game starts.
- Settings for volume, interface size (75-125%), full screen and screen shake, and remappable gamepad buttons. The game is checked at Steam Deck resolution.
- Saves persist in the browser and on desktop, with automatic backup and recovery.

## More

- Design document: [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md)
- Development notes (running, checks, data formats, adding regions and Crucible encounters, publishing): [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md)
- Outstanding work: [TODO.md](TODO.md)

Built in Godot 4.7.
