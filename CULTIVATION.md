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

Progress saves locally to `user://nine_provinces_cultivation.cfg` after a successful progression trial. Practice has no save effects. Cultivation progress does not change overworld attributes or inventory.

Run `godot --headless --script tests/cultivation.gd` after importing the project to test progression using a separate test save.

## Spiritual plane

Seven major trials and ten minor trials lead to combat. A minor encounter occurs when entering a layer or stage numbered 3, 6 or 9. A guardian must fall before the breakthrough is saved. Losing returns you to the start of that attempt. Previously saved stages are safe.

Press **Enter** to cross into a separate first-person arena. The map stays paused until you leave cultivation. The floating court renders at 400×240 with a full-resolution qi layer. To try it directly, press **C**, **P**, **F**, then **Enter**.

- Move with **WASD**, aim with the mouse, sprint with **Shift**, and jump with **Space**. **Caps Lock** or double-tapping **Shift** toggles qi-run.
- Choose a palm technique with **1–3**. Left-click or press **F** to fire toward the crosshair.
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
- **Enter** learns the selected spell. **L** unlocks the full catalog for testing.
- **1 / 2 / 3** assigns a learned spell to a slot. An already equipped spell swaps places.
- **R** restores the original three palms and keeps all learned spells.
- **B / Esc** closes the archive. During fights select a slot with **1–3**, then click or press **F**.

Learned techniques and equipped slots persist in `user://nine_provinces_spells.cfg`. Cooldowns follow each spell across slot changes. The debug screen is the only learning source for now. Future teachers, manuals and breakthroughs can call `spellbook.book.learn(id)` directly.

These are spiritual-plane prototypes. The spell list supplies names and order. The costs, powers and 36 shared effect types are provisional. Utility and support spells have combat interpretations, such as a decoy for Voice Transmission. They do not affect the overworld.

Run `godot --headless --script tests/spells.gd` to validate the catalog and casting.
