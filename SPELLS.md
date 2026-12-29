# Casting spells

Spells work in the open world (player mode) and in the spirit arena.

| Key | Action |
|---|---|
| F | Cast the readied spell |
| Q or Backspace | Freeze time and choose from every spell you know |
| 1 – 9 | Ready the spell on that quick key |
| Mouse wheel | Next or previous quick spell (open world) |
| B | Technique archive: learn new spells |

**The spell menu.** Nothing moves while it is open. Click a spell, or select it and press Enter, to ready it. Left and Right change school. Press 1 – 9 to put the selected spell on a quick key. The readied spell and the quick keys are saved.

**Open world.** Qi and cooldowns work as in the arena. Shots stop at houses, walls, trees and the ground. Three training dummies stand outside every town, near one of its gates. They fall when beaten and get up again after four seconds. Townspeople are never hurt.

- Blink spells stop at walls. Void Walk passes through them.
- Haste makes you faster, leap spells jump higher, and Past-Life Vision slows the townspeople.
- Spirit beasts are targets too. Wolves, tigers, pythons, pandas, turtles and boars fight back when hit. Guard blocks their hits, Reflect returns them and decoys draw them away. They always leave you at least one spirit point.

## Realms

Every spell has a realm. You can learn and cast it once your cultivation reaches that realm, in the world and in trials. Locked spells are grey, with their realm in the archive (B). Spells you learned earlier stay in your book and unlock again when you get there.

| Realm | Spells |
|---|---:|
| Mortal | 5 |
| Body Tempering | 16 |
| Qi Condensation | 25 |
| Foundation Establishment | 16 |
| Golden Core | 16 |
| Nascent Soul | 25 |
| Mahayana | 15 |
| Ascension | 2 |

The three starting palms are always open. Within a school, later spells need a higher realm. Celestial spells start at Nascent Soul, and everyday spells end at Qi Condensation. To change this, edit `REALM_SPAN` for a school or `REALM_OF` for one spell in `scripts/spells/catalog.gd`.

**For developers.** `scripts/spells/world_magic.gd` runs casting in the open world, `cast_menu.gd` is the menu and `spell_fx.gd` holds the drawing shared with the arena. New spells only need a row in `catalog.gd`. Run `godot --headless --script tests/world_spells.gd` to check all of it.
