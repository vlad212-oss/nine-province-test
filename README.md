# Nine Provinces Playground v0.2.13

A Daggerfall-style playground for the wuxia game: the village of
Greenstream, three townsfolk to practise on (Town Folk, Guard, Student),
and basic qi skills. This Godot build now matches the browser space
v0.2.13 look, using the Nine Provinces asset pack (all pack PNGs
are included under `assets/` for tinkering, plus the `NP_Patch/` test
scenes from the wall/crate update).

The mortal world renders chunky at 400×240 — 1.5× Daggerfall's original
320×200 pixel count — upscaled with nearest-neighbour. Qi skills draw
smooth on a full-resolution overlay: the harder the skill, the further
outside the chunkiness it goes.

## What's in v0.2.13 (matching browser space v0.2.13)

- Dusk grade: much darker overall, close to Daggerfall darkness but a
  bit brighter; emissive lattice windows, glowing lanterns and qi pop
  against it.
- Lanterns glow: warm halo + ground light pool on every lantern, real
  flickering OmniLights on alternating road pairs, teahouse and gate.
- Sky: banded dusk gradient with fixed-direction sun and faint stars,
  world-anchored. The panorama image is gone from the skybox.
- 60 FPS cap with an FPS counter (F2 toggles it).
- Collision push-out on trees, bamboo, barrels, crates, sacks, tables,
  drying rack, banner/training posts, lanterns and the characters —
  you can't walk inside stuff.
- Door steps are one low grounded step, door width, flush with the
  plinth; road runs straight through the gate to the horizon with
  stone kerbs, field patches and distant tree lines.
- Qi projectiles, trails, particles, health bars and damage text are
  occluded by buildings instead of shining through them.

## Collision and layout fixes (on top of v0.2.13)

- Round colliders (trees, props, lanterns) now sit where the objects are.
- The player slides around house corners and can't be pushed into a wall.
- Knocked-back townsfolk stop at walls, props and the player.
- The crossroads is clear: two houses moved off the road, the teahouse
  faces the west road, market stalls line the east road, and nothing
  stands inside a house any more.

## Earlier (v0.2.3, vs the old Godot v0.1)

- Title screen: the 400×240 village preview behind the help text;
  press any key or click to enter.
- Houses are proper closed 3D buildings: plaster walls, lattice
  windows and doors flush on the street facade, dark-wood corner posts
  and beam trim, stone skirts, gabled blue/red tiled roofs with plaster
  gables and eaves overhang. The teahouse is bigger, with calligraphy
  banners.
- Grass ground, packed-earth crossroads streets, stone-paved square.
- Billboard sprite props (alpha-scissor cutout, nearest filtering):
  market stalls, water well, red/yellow lanterns along the road,
  banners, crate stacks, barrels, sacks, table and bench, stone
  lanterns, drying rack, porcelain vase.
- 3D village gate you can walk through, with gate banner and
  GREENSTREAM sign (colliders on the posts only).
- Nature billboards: cherry blossom, pine and broadleaf trees, bamboo
  clusters, bushes, rock formations and distant mountain cones.
- Characters are billboard robed sprites (grey swordsman, red warrior,
  white cultivator) with name labels, health bars, hit flash,
  knockback, fall-over at 0 hp and respawn.
- Unchanged from v0.1: WASD + mouse look, sprint, jump, the three qi
  skills (Palm Strike, Qi Palm Wave with rotating ring, Heavenly Palm
  with golden rings), qi bar and regen, damage floaters, H help,
  Esc releases the mouse.

## Controls

- WASD move, mouse look, Shift sprint, Space jump
- Left click / F: cast selected skill
- 1 Palm Strike (a palm-shaped shot from your hand)
- 2 Qi Palm Wave (bigger, with a rotating qi ring)
- 3 Heavenly Palm (huge, smooth, golden ring)
- H toggle help, F2 FPS counter, Esc release mouse, click to recapture

Hit the townsfolk to knock them down; they get back up after a few
seconds. Qi regenerates.

## Run / export

Open `project.godot` in Godot 4.8 and press play, or use the Windows
build (`NineProvincesPlayground.exe` + `.pck`, keep them together).

Export the Windows build from the project folder with the preset
already configured:

```
godot --headless --export-release "Windows Desktop" ../export-windows/NineProvincesPlayground.exe
```

Dev check: run with `-- --screenshot` to save title/town/gate/skill
frames to `/tmp` (`np-title.png`, `np-town.png`, `np-town2.png`,
`np-gate.png`, `playground-palm.png`, `playground-heavenly.png`,
`np-fallen.png`, `np-respawn.png`).

Art: the Nine Provinces asset pack.
