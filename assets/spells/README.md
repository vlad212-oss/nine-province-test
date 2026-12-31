# Spell sprites

The sprites that the spells in [`docs/spell-designs.md`](../../docs/spell-designs.md) need. Numbers in brackets are spell numbers in that file, where the full look of each spell is described.

Rules for all of them:

- Transparent PNG, pixel art with hard edges (the game uses nearest-neighbor filtering).
- Use the file names below and put the files in this folder. New items go into `assets/items/` instead.
- "4 frames" means one PNG with the frames side by side, all the same size. Sizes are width × height of one frame.
- Things that glow: draw them bright on a transparent background, without a glow around them. The game adds the glow.
- "White" means white and light grey only. The game colors these sprites itself.
- No text, except where writing is asked for.

Everything not listed here (lines, waves, rain, mist, beams, rings of light) is drawn by code and needs no sprite.

## 1. First: used by many spells

| File | Size | What to draw |
|---|---|---|
| `state_wet.png` | 16×16 | Water drop |
| `state_burning.png` | 16×16 | Flame |
| `state_frozen.png` | 16×16 | Snowflake |
| `state_poisoned.png` | 16×16 | Green skull |
| `state_bound.png` | 16×16 | Chain link |
| `state_marked.png` | 16×16 | Red eye |
| `state_drunk.png` | 16×16 | Small wine cup |
| `slip_yellow.png` | 32×64 | Blank yellow talisman paper |
| `slip_red.png` | 32×64 | Blank red talisman paper |
| `slip_white.png` | 32×64 | Blank white talisman paper |
| `slip_burning.png` | 32×64, 4 frames | A yellow slip burning away from the bottom |

## 2. Swords (16 to 26)

| File | Size | What to draw |
|---|---|---|
| `sword_flying.png` | 96×24 | Real jian from the side, tip to the right (18) |
| `sword_standing.png` | 32×80 | The same jian stuck in the ground, tip hidden (18, 20) |
| `sword_qi_standing.png` | 32×80 | White. See-through sword of qi stuck in the ground (24) |
| `sword_rusty.png` | 96×24 | Rusty jian from the side, tip to the right (26) |
| `spirit_sword.png` | 48×128 | White. See-through blade pointing up, with a talisman slip inside it (talisman making) |
| `sword_crane.png` | 96×64, 4 frames | Blue crane made of blades, flying (21) |
| `sword_leaf.png` | 16×16, 4 frames | Autumn leaf shaped like a small blade, turning (22) |

## 3. Talisman making

| File | Size | What to draw |
|---|---|---|
| `talisman_desk.png` | 1200×720 | Wooden desk from above, with an empty space for the paper in the middle and a book on the left |
| `drawing_paper.png` | 360×560 | Large blank yellow paper to draw on, with a thin red border |
| `talisman_seal.png` | 64×64 | Red seal stamp, used as the finish button |
| `talisman_brush.png` | 48×96 | Brush with a wet black tip, tip at the bottom left. This is the mouse pointer |
| `spirit_animal.png` | 64×48, 4 frames | White. Small spirit animal running to the right, for the Beast sign |

New items, 64×64, in `assets/items/`:

| File | Item | What to draw |
|---|---|---|
| `talisman_primer.png` | Talisman Primer | Thin thread-bound book with a yellow slip on the cover |
| `book_of_hidden_signs.png` | Book of Hidden Signs | Thick dark book with a red sign on the cover |
| `loose_old_page.png` | Loose old page | Torn, stained page with one sign |
| `talisman_paper.png` | Talisman paper | Small stack of yellow slips |
| `talisman_ink.png` | Talisman ink | Ink stone with black ink |
| `beast_blood_ink.png` | Beast blood ink | Small jar of dark red ink |

The signs themselves come from the drawing instructions in `docs/spell-designs.md`. Draw no sprites for them yet.

## 4. Dharma Form (2)

A giant see-through figure of light, seen from behind, because it stands behind the player and faces the same way. Start with the monk only. The others can come later.

| File | Size | What to draw |
|---|---|---|
| `player_back.png` | 64×112 | The player from behind |
| `dharma_monk.png` | 512×640 | Monk with a hundred arms, whole body, from behind (Palm & Fist) |
| `dharma_hand_left.png` | 256×256 | Huge open left hand of light, from behind |
| `dharma_hand_right.png` | 256×256 | Huge open right hand of light, from behind |

Later, all 512×640 and from behind:

| File | School | What to draw |
|---|---|---|
| `dharma_swordsman.png` | Sword Qi | Faceless swordsman |
| `dharma_general.png` | Fire | General in burning armour |
| `dharma_river_woman.png` | Water & Ice | Woman with rivers for sleeves |
| `dharma_tree_man.png` | Wood | Old man grown out of a tree |
| `dharma_snake_woman.png` | Poison | Veiled woman with a snake around her arms |
| `dharma_guardian.png` | Earth & Metal | Bronze temple guardian |
| `dharma_drummer.png` | Wind & Lightning | Drummer with a ring of drums |
| `dharma_dancer.png` | Movement | Dancer with crane wings |
| `dharma_physician.png` | Healing | Physician with a gourd |
| `dharma_judge.png` | Seals | Judge with a brush |
| `dharma_face.png` | Soul & Mind | A calm face with closed eyes, seen from the front |
| `dharma_horned_shadow.png` | Demonic | Horned shadow, too thin |
| `dharma_stars.png` | Celestial | Figure made of stars |
| `dharma_innkeeper.png` | Everyday | Giant innkeeper with a broom |

## 5. Nascent Soul Wandering (1)

| File | Size | What to draw |
|---|---|---|
| `infant_soul.png` | 48×64, 4 frames | Small glowing child of light, floating with crossed legs |
| `player_sitting.png` | 72×72 | The player sitting in meditation, seen from the front |

## 6. Creatures

Facing right, one walking or flying loop each.

| File | Size | What to draw |
|---|---|---|
| `flame_serpent.png` | 128×64, 4 frames | Snake of fire with its head raised (29) |
| `vermilion_bird.png` | 128×128, 4 frames | Burning red bird rising with open wings (30) |
| `river_dragon.png` | 160×128, 4 frames | Dragon of water (37) |
| `tortoise_snake.png` | 64×32, 4 frames | Dark snake moving, for the tortoise shell (41) |
| `poison_snake.png` | 32×32, 4 frames | Snake of green light (49) |
| `poison_scorpion.png` | 32×32, 4 frames | Scorpion of green light (49) |
| `poison_centipede.png` | 32×32, 4 frames | Centipede of green light (49) |
| `poison_toad.png` | 32×32, 4 frames | Toad of green light (49) |
| `poison_spider.png` | 32×32, 4 frames | Spider of green light (49) |
| `red_crow.png` | 32×32, 4 frames | Red crow flying (101) |

## 7. Big objects

| File | Size | What to draw |
|---|---|---|
| `buddha_finger.png` | 64×192 | Stone pillar shaped like a finger (8) |
| `golden_palm.png` | 256×256 | Golden palm seen from below, falling (9) |
| `furnace.png` | 160×192 | Closed bronze furnace on three legs, with an orange glow in the gaps (33) |
| `tortoise_plate.png` | 64×64 | Dark six-sided plate of ice (41) |
| `giant_root.png` | 128×256 | Thick root coming out of the ground (47) |
| `rock_spear.png` | 64×160 | Spear of rock (52) |
| `golden_bell.png` | 192×224 | See-through golden bell with old writing around it (54) |
| `small_mountain.png` | 256×192 | Small mountain with pine trees (55) |
| `city_wall.png` | 256×160 | Piece of city wall with towers and flags. Left and right edges must fit together (58) |
| `purple_eye.png` | 128×64, 4 frames | Violet eye opening (65) |
| `white_lotus.png` | 128×64, 4 frames | White lotus opening (77) |
| `karma_wheel.png` | 128×128 | Golden wheel with eight spokes (89) |
| `black_book.png` | 96×64, 4 frames | Black book opening and turning to an empty page (104) |
| `black_palm.png` | 256×256 | Black palm with an eye in the middle, falling (105) |
| `soul_rose.png` | 160×224, 4 frames | Silver rose opening (107) |
| `sky_gate.png` | 256×320, 3 frames | White gate: closed, half open, open with light behind (110) |
| `sky_scroll.png` | 512×96 | Long open scroll with empty paper (111) |
| `sky_shard.png` | 64×64, 4 frames | Four different pieces of broken sky with stars on them (112) |

## 8. Small things

| File | Size | What to draw |
|---|---|---|
| `red_feather.png` | 32×48 | Red phoenix feather (32) |
| `ice_needle.png` | 48×8 | Ice needle, tip to the right (39) |
| `vine_seed.png` | 16×16 | Green seed (43) |
| `vine.png` | 32×96, 4 frames | Green vine whipping up out of the ground (43) |
| `thorn_bush.png` | 64×64 | Bramble with long thorns (44) |
| `flowers.png` | 32×32, 4 frames | Four different flowers (46) |
| `step_cloud.png` | 64×32 | Small flat cloud to stand on (70) |
| `golden_needle.png` | 8×48 | Golden needle, tip down (79) |
| `trigram.png` | 32×32, 8 frames | White. The eight trigram signs: heaven, lake, fire, thunder, wind, water, mountain, earth (85) |
| `element_stone.png` | 32×32, 5 frames | Five stones: green, red, yellow, white, black (86) |
| `finger_flame.png` | 16×24, 4 frames | Small candle flame (115) |
