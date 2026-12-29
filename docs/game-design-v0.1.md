# Nine Provinces — Game Design v0.1

*Working design, 28 December 2026. Direction: Daggerfall-style, 90s 2.5D pixel
graphics. Story/world from the Nine Provinces world bible; he may modify the story later.*

## The pitch in one paragraph

A first-person open-world wuxia RPG in the style of *The Elder Scrolls II: Daggerfall* (1996):
a huge procedurally-populated world of walled towns, sect mountains, forests, rivers and
dungeons, rendered as low-resolution pixel art with billboard sprites, where you are not a chosen
one but a person with an awakening grade, a family or lack of one, debts, and a whole Murim that
does not care about you until you make it. You cultivate, join or refuse factions, take work,
make enemies, grow old, and decide for yourself how high is high enough.

## Look and feel: 90s 2.5D pixel

- **Rendering:** true 3D geometry for terrain, buildings and interiors, textured with chunky
  pixel-art textures; people, beasts, trees and props as 2D billboard sprites that always face
  the camera, Daggerfall-style. Rendered at **400×240 internal resolution** — exactly 1.5×
  Daggerfall's original 320×200 pixel count (96,000 vs 64,000 pixels, by design,
  28 December 2026) — and upscaled with nearest-neighbour so pixels stay sharp and big.
  Sprites and textures are authored above that resolution and downsampled, so silhouettes
  read cleanly at 400×240 instead of dissolving into noise.
- **Palette:** limited, earthy, per-province tinting — green riverlands, pale snow forest,
  red iron hills, sand-yellow marches. Fog/draw distance short, like the 90s, which also hides
  the procedural seams.
- **Sprites:** hand-authored style from the concept art: town folk, merchants, guards, students,
  cultivators, spirit beasts. Directional sprites where it matters (enemies), single-facing
  where it doesn't (townsfolk), exactly the old compromise.
- **Qi breaks the chunkiness (28 December 2026):** the mortal world is chunky
  400×240 pixels, but qi effects are allowed outside that look, and the more difficult the
  skill, the further outside it goes. Basic qi techniques are only slightly finer than the
  world — small smooth particles in a chunky scene. Mid-level skills render as smooth,
  flowing, high-resolution ribbons, glows and distortions that clearly do not belong to the
  pixel grid. High-level skills, breakthroughs and tribulation are fully smooth and luminous,
  as if heaven itself refuses to be pixelated. This is a power language the player learns to
  read at a glance: the smoother and more beautiful an effect is, the more dangerous the
  person using it. It also carries lore — cultivation is literally escaping the coarse,
  mortal rendering of the world, one realm at a time, toward ascension.
- **UI:** chunky framed panels, a character sheet that looks like a sect register, a map you
  draw in as you travel, journal entries in plain text. No quest markers by default; directions
  are given as directions ("east gate, then follow the river"), Daggerfall-style.
- **Sound:** MIDI-flavoured music per province, sparse ambient loops, synthesized effects.

## The world

- **Nine provinces, 180 named towns** (1 main, 1 big, 6 medium, 12 small each) from the
  gazetteer, placed on a world map; between them, procedural wilderness: forests, hills,
  rivers, roads, shrines, ruins, beast territory.
- **Towns are generated from templates** seeded per town, so Greenstream is always Greenstream:
  same streets, same blacksmith, same people with names, schedules and opinions. Main towns are
  big and hand-tuned; small towns are a street, a well, an inn and a problem.
- **Interiors:** houses, inns, shops, academies, sect halls, temples — enterable, with owners,
  locks, and consequences for stealing. Daggerfall's "every door opens" is the standard.
- **Dungeons:** sect ruins, tombs, beast lairs, flooded caves, the City of Bells, forbidden
  battlefields from the Demonic Calamity. Procedural layouts with authored set-pieces.
- **Travel:** walk it if you want (it will take a long time, as it should), or fast-travel by
  road/river/caravan with time, cost and ambush risk. The map is a place, not a menu.
- **Calendar and aging:** days, seasons, festivals, awakening ceremonies every year. You age.
  Cultivation stretches your lifespan; it does not stop the clock for everyone else.

## The character

- **Creation is the awakening:** at character creation you touch the stone at age 8 — grade
  (Mortal to Heaven, weighted by rarity), physique, elemental affinity, family background
  (farmer, merchant, clan, orphan, sect servant…), province and town. The scenario child is one
  possible life, not the protagonist.
- **Or start later:** age 16 or adult starts for players who want to skip childhood; the grade
  roll and background still apply, with a short generated history.
- **Stats and skills:** attributes (body, agility, endurance, perception, will, charisma, luck)
  and use-based skills in the Daggerfall/Elder Scrolls manner — sword, fist, lightness,
  medicine, alchemy, stealth, speech, appraisal, beast handling… Skills improve by doing,
  trainers and manuals accelerate, talent caps how far and how fast.
- **Cultivation is the second progression:** Body Tempering → Qi Condensation → Foundation
  Establishment → Golden Core → Nascent Soul → Mahayana → Ascension. Each realm changes what the world
  lets you do: jump higher, run on water, sense qi, fly on a sword, survive what kills mortals.
  Breakthroughs are events, not level-ups: preparation, pills, chosen ground, heart demons,
  tribulation lightning.
- **Grade is potential, not destiny:** a Mortal-grade character can become a master craftsman,
  a rich merchant, a feared poisoner, or — at great cost — a cultivator anyway. The world
  reacts to your grade; the game does not end because of it.
- **Mahayana** is the last playable realm before ascension. At Early, shelter a
  travelling party. At Middle, hold a courtyard. At Late, cover a town square.
  At Perfect, carry the domain into the final lightning tribulation. Expanding
  the boundary or absorbing a blow spends qi from the same reserve used for attacks.
  A player defending a crowded ferry can hold the whole landing briefly or escort
  smaller groups across under a narrower shield. Show the boundary as a thin ring
  of clear air where rain, dust and loose leaves turn aside.

## Factions, reputation, work

- **Joinable factions:** orthodox sects, great clans, academies, Six Doors, escort agencies,
  merchant houses, Beggar Sect, Medicine Valley, unorthodox groups, and the Heavenly Demon Cult
  with its addon scriptures as real in-game books. Rank brings duties, techniques, enemies.
- **Reputation is local and remembered:** each town, faction and family tracks what you did.
  Debts, life-debts, grudges and face are systems, not flavour.
- **Work:** procedural quests in Daggerfall style — escort, delivery, hunt the beast, find the
  missing disciple, clear the ruin, mediate the feud, steal the manual — generated from faction
  needs and local problems, plus authored quest lines for the big story beats (the ill Emperor,
  the Khan, the cracked spirit vein, pirate taxes).
- **Law and crime:** town guards, bounties, surrender, prison, execution for the worst.
  Stealing from a sect is a different crime from stealing from a farmer, and both remember.

## Combat and danger

- **Real-time first-person**, mouse-directed swings in the Daggerfall manner (drag to slash,
  thrust, chop), blocking, dodging, lightness movement. Techniques are unlockable moves with
  qi costs; internal arts change your numbers and your options.
- **Enemies:** bandits, beasts, sect disciples, assassins, demonic cultivators, soldiers,
  and people you have personally offended. Numbers, terrain, poison and exhaustion matter;
  a Foundation master can still die stupidly.
- **Spirit beasts** roam by territory and season, Rank 1–4, with tribute arrangements,
  hunting law, cores and materials. Beast tides are world events.
- **Death and injury:** crippling injuries, meridian damage, poison, qi deviation. Death is
  permanent by default (with options), because a life in this world is the story.

## The story

No chosen one. The era provides pressure — succession crisis, steppe unification, pirates,
a cracked spirit vein near Celestial Peak drawing every faction to Cangjiang — and the player
provides the protagonist. Authored content is faction quest lines, ascension lore, the
scriptures as readable books, and endings that are really just: what did your life amount to,
and who remembers it.

## Technology sketch

- **Engine:** Godot 4 (same as Ironclad Isle), 3D world with billboard sprites, low-resolution
  viewport upscaled, pixel textures with nearest filtering.
- **Generation:** seeded procedural towns/dungeons/wilderness from authored templates and
  name lists; the 180 gazetteer towns as fixed anchors with fixed seeds.
- **Data-driven:** factions, techniques, items, quests and dialogue in editable data files,
  so the world can grow without recompiling the game.
- **Saves:** full character + world state; ironman optional.

## Scope plan

1. **Vertical slice:** Cangjiang only — Greenstream, Whispering Woods, Celestial Peak foothills,
   Black Crane Port, Azure Crane Academy, one dungeon, awakening character creation, basic
   cultivation to Qi Condensation, guards/law, escort and beast-hunt quests.
2. **Systems pass:** factions and reputation, breakthroughs and tribulation, economy, crime,
   aging and calendar, procedural quests.
3. **World pass:** remaining eight provinces, 180 towns, faction quest lines, beast tides,
   endgame realms and ascension.

## Open decisions

- First build scope: vertical slice in Cangjiang, or whole-map procedural skeleton first?
- Starting age: awakening at 8 with childhood years, 16, adult, or player's choice?
- Combat feel: pure Daggerfall mouse-swing, or click-to-attack with technique hotbar?
- Death: permadeath default, reload, or crippling-and-continue?
- Language: English first, Slovak first, or both from the start?
