# Casting spells

Spells work in the open world (player mode) and in the spirit arena.

| Key | Action |
|---|---|
| Left click or F | Cast the readied spell |
| Q or Backspace | Freeze time and choose from every spell you know |
| 1 – 9 | Ready the spell on that quick key |
| Mouse wheel | Next or previous quick spell (open world) |
| B | Technique archive: learn new spells |

In the open world, the first click captures the mouse. After that, clicks cast.

**The spell menu.** Nothing moves while it is open. Click a spell, or select it and press Enter, to ready it. Left and Right change school. Press 1 – 9 to put the selected spell on a quick key. The readied spell and the quick keys are saved.

**Open world.** Qi and cooldowns work as in the arena. Shots stop at houses, walls, trees and the ground. Three training dummies stand outside every town, near one of its gates. They fall when beaten and get up again after four seconds. Townspeople are never hurt.

- Blink spells stop at walls. Void Walk passes through them.
- Haste makes you faster, leap spells jump higher, and Past-Life Vision slows the townspeople.
- Guard, Reflect, Rebirth and decoys have nothing to protect you from yet, because the open world has no enemies.

**For developers.** `scripts/spells/world_magic.gd` runs casting in the open world, `cast_menu.gd` is the menu and `spell_fx.gd` holds the drawing shared with the arena. New spells only need a row in `catalog.gd`. Run `godot --headless --script tests/world_spells.gd` to check all of it.
