# Nine Provinces Map (Godot)

Open this folder's project.godot in Godot 4.8 and press F5. This is the main
game. (It used to live in map-godot/.)

`backup/greenstream-playground/` holds the first one-village test, with the qi
skills and combat. Godot ignores the backup folder here. To open the old
project, import its own project.godot.

Town data lives in scripts/towns.gd.

## World

- 24.9 x 18.0 km, nine provinces in world layout (Zhongzhou centre,
  Cangjiang south-centre, Donghai east coast with the Eastern Sea,
  Nanling southern ranges, Xichuan western basin, Xisha far-west
  sandsea, Beiyuan northern steppe, Xuebei northeast snow forest,
  Hedong eastern iron hills).
- All 180 towns (1 main / 1 big / 6 medium / 12 small per province),
  names, populations and known-for notes from the province gazetteer;
  positions adapted from the province map layout.
- Generated heightmap terrain (256×192 playable cells plus 46 outer cells on each side) with province biome
  vertex colours, relief x1.2 feel, inland Celestial Peak at ~950 m,
  Nanling massif with a softer west flank, rivers running downhill, eastern sea.
- Snowy border ranges enclose the Eastern Sea. The corners feature sandstone terraces, glacial ridges, karst hills and coastal stacks with scattered groves.
- Connected roads follow terrain triangles and wind around steep ground. Raised stone bridges carry
  the walking surface over river crossings.
- 12,960 houses and inns, tiered walls, open gates, market stalls,
  capital pavilions and big-city pagodas. Nearby buildings use detailed
  meshes and distant districts use simplified silhouettes.
- 54 named natural places from the web map (scripts/places.gd). They are
  names and notes only: most have no landmark model or water of their own.
- Regional tree and grass sprites, dusk panorama and pooled lantern lights.
- Full-resolution labels and HUD. The playground keeps its 400×240 viewport.

## Controls

Free cam (default, starts high over Black Crane Port):

- WASD fly, mouse look (click captures, Esc releases, drag also works)
- Q/E turn, R/F (or Space/Ctrl) up/down, Shift fast, wheel = speed

Player mode (Tab or V to switch; first spawn south of Greenstream):

- WASD move, mouse look, Shift sprint (9 m/s vs 5 m/s walk),
  Space jump, CapsLock or double-tap Shift = qi-run (30 m/s)
- F casts the readied spell, Q freezes time to choose one,
  1-9 and the mouse wheel use the quick keys (see SPELLS.md)
- Terrain following at 1.48 m eye height; switching back to free cam
  keeps your position. F2 toggles the FPS counter (60 FPS cap). Below it are
  the share of a frame the graphics card needs and the sharpness of the 3D world.
- F3 turns spell debug mode on and off: every spell, free (see SPELLS.md)

## Automatic resolution

The game aims to keep the graphics card under 90% of a 60 FPS frame (15 ms). When
drawing takes longer, the 3D world is drawn at a lower resolution, down to half,
and gets sharp again when there is room. Menus always stay sharp; the
floating town names belong to the 3D world and do not. If a
lower resolution does not help, it goes back to full and tries again after a
minute. See `scripts/auto_resolution.gd`.

## Start-up

The first start calculates the terrain and roads and saves them to
`user://world_cache.bin`. Later starts read that file. It is calculated again
by itself when the world code or the town list changes, so nothing needs to be
cleared by hand. See scripts/world_cache.gd.

## Render distance

Buildings, walls and trees are drawn up to a quarter of the map's longer side away
(about 6.2 km), rocks up to 2.5 km and town grass up to 600 m. Houses and walls use
simple shapes beyond 1.25 km. Land, water, roads and mountains are always drawn. The
numbers are the `SEE_` lines in `scripts/map.gd`.

## Scope and checks

This is an exploration scene. Buildings, walls, bridge rails and
tree trunks are solid for the player. Buildings have no interiors.
Rivers follow the terrain visually, and the water runs up to 4.5 times as fast
where the bed is steep. The ground is planned on a 256 × 192 grid and drawn on one
twice as fine; change `FINE` in `scripts/map.gd` for more or fewer polygons. `SUMMITS` there sets the
height and width of the four named mountains. The map has no fluid simulation.

Run `godot --headless --import` then `godot --headless --script tests/world.gd`
from this directory to check the generated world.

## Spirit beasts

Nine regional species live in spawn zones across the map. Deer and foxes flee when hit. Other beasts can fight back, but their attacks leave you at least 1 HP.

The 2.5D actors use nearest-filtered sprites. Each beast PNG in `assets/sprites/` has eight view rows and sixteen 128×88 frames per row. Columns 1–2 show idle breathing, 3–8 walking, 9–12 attacks and 13–16 falling. The feet sit 75 pixels below the top of each frame. Run `godot --headless -s tests/sprites.gd` to check direction selection and combat poses.

### Spawn zones

The map generates spawn zones with one extra [named guardian](GUARDIANS.md) per natural place. The current seed has 387 zones with room for 1,410 beasts:

| Zones | Number | Beasts | Realms |
|---|---|---|---|
| Natural places, such as the Whispering Woods | 54 | 388 | set per place |
| Outside each town | 180 | 440 | Mortal to Qi Condensation |
| Wilderness | 153 | 582 | stronger further from towns |

A zone fills at random when you come near and empties when you are far away. Stronger beasts live near its middle. A beaten beast is replaced by a new one elsewhere in the zone, after 2 minutes for a Mortal and up to 9 for an Ascension beast. Change realms and numbers at the top of `scripts/spells/spawn_zones.gd`. `tests/river_wildlife.gd` fills every zone and prints the totals.

### Beast realms

![Nine species, from Mortal on the left to Ascension on the right](docs/beast_realms.png)

Each column shows the same idle frame at native sprite resolution. In the world, size increases gradually for seven species. Both foxes keep their original size.

| Column | Realm | Health | Damage per hit |
|---|---|---|---|
| 1 | Mortal | ×1 | 1 |
| 2 | Body Tempering | ×1.3 | 1 |
| 3 | Qi Condensation | ×1.7 | 1 |
| 4 | Foundation Establishment | ×2.3 | 1.5 |
| 5 | Golden Core | ×3 | 2 |
| 6 | Nascent Soul | ×4 | 2.5 |
| 7 | Mahayana | ×5.5 | 3 |
| 8 | Ascension | ×8 | 4 |

| Row | Beast | Ascension size |
|---|---|---|
| 1 | Jade-Hoof Deer | 135% |
| 2 | Moon Fox | 100% |
| 3 | Reef Turtle | 185% |
| 4 | Jade Python | 155% |
| 5 | Ironback Panda | 144% |
| 6 | Mirage Fox | 100% |
| 7 | Steppe Wolf | 126% |
| 8 | White Tiger | 150% |
| 9 | Ironhide Boar | 160% |

Mortal sheets live in `assets/sprites/`. Higher forms live in `assets/beasts/realms/<species>/<realm>.png`. The spawn zone determines each beast's realm. Mortal health depends on the species: 144 for deer and boars, 420 for pythons and tigers and 268 for the rest. Pass an optional fourth argument (0–7) to the beast constructor to preview a specific realm.

To regenerate all 63 higher sheets from the Mortal artwork, run `godot --headless -s tests/bake_beast_realms.gd`. This replaces those sheets. Reimport and run `godot --headless -s tests/beast_realms.gd` to verify them.
