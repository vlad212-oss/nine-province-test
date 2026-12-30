# Casting spells

Spells work in the open world (player mode) and in the spirit arena.

| Key | Action |
|---|---|
| F | Cast the readied spell. Hold it for the Qi Palm |
| Q or Backspace | Freeze time and choose from every spell you know |
| 1 – 9 | Ready the spell on that quick key |
| Mouse wheel | Next or previous quick spell (open world) |
| B | Technique archive: learn new spells |

**The Qi Palm.** Everyone starts with it. A tap uses 8% of your full qi. Hold F and more qi flows in, up to all of it after two seconds, and the palm gets bigger, stronger and flies farther. It leaves when you release F. Qi keeps refilling while you hold.

| Realm | Palm | Qi | Damage | Range | Width to each side |
|---|---|---:|---:|---:|---:|
| Mortal | Tap | 8 | 18 | 20 m | 1 m |
| Mortal | All your qi | 100 | 200 | 60 m | 2.2 m |
| Golden Core | All your qi | 260 | 600 | 86 m | 2.9 m |
| Ascension | All your qi | 600 | 1,600 | 121 m | 4 m |

Opening a menu, meditating or changing spells before you release gives the qi back. The numbers are in `palm()` in `scripts/spells/catalog.gd`.

**Trying spells out.** Press F3 for debug mode. Every spell is open and free, without cooldowns, and the mouse wheel goes through all of them. Q lists them all too. Spells keep the strength of your realm. F3 again brings back your own spells and quick keys, and nothing you changed meanwhile is kept or saved. Beasts you beat still give qi and cores. Debug works in practice fights, but it ends when you start a real breakthrough.

**Walls.** Buildings, roofs and hills stop spells and hide them. A target behind one is safe, also from area and chain spells. Trees, rocks and fences stop shots too. Void Walk still passes through walls.

**The spell menu.** Nothing moves while it is open. Click a spell, or select it and press Enter, to ready it. Left and Right change school. Press 1 – 9 to put the selected spell on a quick key. The readied spell and the quick keys are saved.

**Open world.** Qi and cooldowns work as in the arena. Shots stop at houses, walls, trees and the ground. Three training dummies stand outside every town, near one of its gates. They fall when beaten and get up again after four seconds. Townspeople are never hurt.

- Blink spells stop at walls. Void Walk passes through them.
- Haste makes you faster, leap spells jump higher, and Past-Life Vision slows the townspeople.
- Spirit beasts are targets too. Wolves, tigers, pythons, pandas, turtles and boars fight back when hit. Guard blocks their hits, Reflect returns them and decoys draw them away. They always leave you at least one spirit point.

## Realms

There are 118 spells, and every spell has a realm. You can learn and cast it once your cultivation reaches that realm, in the world and in trials. Locked spells are grey, with their realm in the archive (B). Spells you learned earlier stay in your book and unlock again when you get there.

| Realm | Spells |
|---|---:|
| Mortal | 3 |
| Body Tempering | 16 |
| Qi Condensation | 25 |
| Foundation Establishment | 16 |
| Golden Core | 16 |
| Nascent Soul | 25 |
| Mahayana | 15 |
| Ascension | 2 |

The Qi Palm is always open. Within a school, later spells need a higher realm. Celestial spells start at Nascent Soul, and everyday spells end at Qi Condensation. To change this, edit `REALM_SPAN` for a school or `REALM_OF` for one spell in `scripts/spells/catalog.gd`.

**For developers.** `scripts/spells/world_magic.gd` runs casting in the open world, `cast_menu.gd` is the menu and `spell_fx.gd` holds the drawing shared with the arena. New spells only need a row in `catalog.gd`. Run `godot --headless --script tests/world_spells.gd` to check all of it.

## Qi and spell art

The same renderer handles player spells in the overworld and the spirit plane. Each of the 14 schools has a pixel silhouette in `scripts/spells/qi_art.gd`. Fixed spells use their listed qi cost, including in free debug casting. Qi Palm uses the fraction charged beyond a tap, so a tap stays pixelated at every realm.

| Listed qi | Visual treatment |
|---|---|
| 0–17 | Hard pixel edges on the 400×240 grid, including trails and impacts |
| 18–27 | Finer pixels and a stepped outer ring |
| 28–36 | Shaded core, curved trails and a tilted 3D orbit |
| 37+ | Second counter-rotating projectile orbit and denser sparks |

The high-detail effects still obey world depth and the active viewport resolution. The spirit plane renders its world at 400×240. Run `godot --headless -s tests/qi_art.gd` to check pixel alignment and depth at both viewport sizes.
