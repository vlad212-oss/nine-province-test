# Breakthroughs

Open the standalone map and press **C** in player or free-camera mode. The world pauses. Press **Enter** to attempt the displayed trial, or **Esc** to leave. A failed or abandoned attempt costs no progress.

Press **P** at the ready screen for practice. Use the left and right arrows to browse all 13 games. Press **Enter** to play or **V** on a major trial to preview its animation. Press **P** again at the ready or results screen to return to your saved path.

| Realm entered | Major trial | Animation | Stage game |
|---|---|---|---|
| Body Tempering | Iron marrow | Nine tempering waves | Rooted stance |
| Qi Condensation | Open the meridians | Spiraling qi | Silk current |
| Foundation Establishment | The still lake | Liquid foundation | Pour the foundation |
| Golden Core | Forge the sun | Core fusion | Twin furnaces |
| Nascent Soul | Echo of the self | Emerging spirit | Heart demon |
| Mahayana | The Great Vehicle | Rain-deflecting domain | Shelter the ferry |
| Ascension | Nine thunderbolts | Heavenly gate | Final crossing |

A major success enters the first stage of a realm. The next eight advances in each nine-layer realm use that realm's stage game. Foundation, Nascent Soul and Mahayana progress through Early, Middle, Late and Perfect. Golden Core uses Cracked, Whole and Radiant as sequential stages for this prototype. The complete path has 27 minor advances and seven major crossings.

Progress saves locally to `user://nine_provinces_cultivation.cfg` after a successful progression trial. Practice has no save effects.

Run `godot --headless --script tests/cultivation.gd` after importing the project to test progression using a separate test save.

## Qi and realms

You need enough gathered qi before you can try to advance. A breakthrough does not use the qi up, and failing costs none.

| Realm | Qi to enter | Spell damage | Qi for casting | Spirit points |
|---|---:|---:|---:|---:|
| Mortal | 0 | ×1 | 100 | 5 |
| Body Tempering | 50 | ×1.3 | 120 | 5 |
| Qi Condensation | 500 | ×1.7 | 150 | 6 |
| Foundation Establishment | 1,500 | ×2.3 | 200 | 7 |
| Golden Core | 4,000 | ×3 | 260 | 8 |
| Nascent Soul | 10,000 | ×4 | 340 | 9 |
| Mahayana | 25,000 | ×5.5 | 440 | 10 |
| Ascension | 60,000 | ×8 | 600 | 12 |

Layers and stages are spaced evenly between two realms, for the qi needed as well as for damage and casting qi. Damage grows like beast health, so a beast of your own realm always takes about the same number of hits.

Entering some realms takes more than qi. The cultivation screen lists it, and shows what you already have. Goods and money are used up only when you succeed.

| Realm entered | Also needed |
|---|---|
| Body Tempering | Nothing |
| Qi Condensation | 1 Ginseng and 2 Herbal salves |
| Foundation Establishment | 2 Qi Condensation cores, in a place where meditation gives 10 qi or more |
| Golden Core | 3 Foundation cores and 10 gold |
| Nascent Soul | 2 Golden cores and any Soul & Mind spell |
| Mahayana | 2 Nascent Soul cores, on a mountain: Mount Song, Celestial Peak, Hundred Thousand Peaks or Rim Mountains |
| Ascension | 1 Mahayana core and 10 low spirit stones, on Celestial Peak |

Layers and stages inside a realm need only qi. Change the list in `REQUIRES` in `scripts/cultivation/breakthrough.gd`. Run `godot --headless --script tests/requirements.gd` to check it.

How to gather qi:

- **Meditate:** press **M** in the world. You gather 2 qi per second, and up to 16 where strong beasts live, such as Celestial Peak. Moving, casting or being hit ends it.
- **Beat spirit beasts:** 5, 15, 40, 120, 350, 900, 2,500 or 6,000 qi, from Mortal to Ascension.

The numbers are at the top of `scripts/cultivation/breakthrough.gd` and `scripts/spells/world_magic.gd`. Trials in the spiritual plane are the same for everyone.

## Spiritual plane

Seven major trials and ten minor trials lead to combat. A minor encounter occurs when entering a layer or stage numbered 3, 6 or 9. A guardian must fall before the breakthrough is saved. Losing returns you to the start of that attempt. Previously saved stages are safe.

Press **Enter** to cross into a separate first-person arena. The map stays paused until you leave cultivation. The floating court renders at 400×240 with a full-resolution qi layer. To try it directly, press **C**, **P**, **F**, then **Enter**.

- Move with **WASD**, aim with the mouse, sprint with **Shift**, and jump with **Space**. **Caps Lock** or double-tapping **Shift** toggles qi-run.
- Press **F** to cast the readied spell. **1–9** readies a quick spell and **Q** freezes time to choose from every spell you know.
- **Esc** retreats to the original map position. After victory or defeat, **Esc** returns from the results screen.

| Key | Technique | Qi | Damage | Cooldown |
|---|---|---:|---:|---:|
| 1 | Palm Strike | 8 | 18 | 0.45 s |
| 2 | Qi Palm Wave | 22 | 34 | 1.1 s |
| 3 | Heavenly Palm | 55 | 80 | 2.6 s |

Each encounter starts with 100 qi and five spirit points. Qi regenerates at 11 per second. Sidestep the red blade path, jump above a guard's shockwave and dodge the seer's volley along the gold lines. Later guardians switch attacks and bring allies. These palm techniques are available inside the spiritual plane.

Run `godot --headless --script tests/spirit_travel.gd` to check the round trip from the map.

## Debug technique archive

Press **B** from the map, cultivation screen or spiritual plane to pause and browse. In a shop, B still buys merchandise. The archive follows the 120 IDs and 14 schools in `docs/spell-names-v0.1.md`.

- **Left / Right** selects a school. **Up / Down** or the mouse wheel selects a technique.
- **Enter** learns the selected spell. **L** learns everything your realm allows.
- **1–9** puts a learned spell on a quick key. An already equipped spell swaps places.
- **R** restores the original three palms and keeps all learned spells.
- **B / Esc** closes the archive. See SPELLS.md for casting.

Learned techniques and equipped slots persist in `user://nine_provinces_spells.cfg`. Cooldowns follow each spell across slot changes. The debug screen is the only learning source for now. Future teachers, manuals and breakthroughs can call `spellbook.book.learn(id)` directly.

These are prototypes. The spell list supplies names and order. The costs, powers and 36 shared effect types are provisional. Utility and support spells have combat interpretations, such as a decoy for Voice Transmission.

Run `godot --headless --script tests/spells.gd` to validate the catalog and casting.
