# Nine Provinces spell designs

Design only: none of this is in the game yet. Copied from the design doc on 31 December 2026.

The sprites these spells need are listed in [`assets/spells/README.md`](../assets/spells/README.md).

## How spells should feel

Every spell gets its own shape, its own way of being used and one trick worth discovering. A flying ball is only one of twelve shapes, and few spells keep it.

| Shape | What it looks like |
| --- | --- |
| Strike | A blow right in front of you, with weight and a shake of the screen |
| Thrown | Something that flies: a blade, a needle, a talisman, a fireball |
| Line | Reaches everything between you and the crosshair at once |
| Wave | Rolls forward over the ground and follows hills |
| Ground | Marks a place that keeps working after you leave it |
| Wall | Blocks paths, shots and beasts |
| From above | Falls from the sky where you aim, with a shadow first |
| Around you | A field that moves with you |
| On you | Changes your hands, skin, eyes or speed |
| Summon | A figure or animal that acts by itself |
| Link | A thread or chain between two things |
| World | Changes time, weather, light or gravity for a while |

### Two kinds of health

Everyone has a body and a soul, and each has its own health. Both grow with your realm.

- **HP (health points).** The health of the body, the normal health every mortal has. Blows, blades, fire and poison take it. At zero, you fall.
- **SP (spirit points).** The health of the soul. Only spells that attack the soul take it, and armour does not protect it. At zero, the soul goes dark and you pass out, even if the body is unhurt. Meditating brings it back.

Where a spell only says damage, health or healing, it means HP.

| Realm | HP | SP |
| --- | --- | --- |
| Mortal | 25 | 10 |
| Body Tempering | 35 | 15 |
| Qi Condensation | 50 | 25 |
| Foundation | 70 | 40 |
| Golden Core | 100 | 60 |
| Nascent Soul | 140 | 110 |
| Mahayana | 190 | 190 |
| Ascension | 250 | 250 |

### States that spells leave behind

Spells work together through seven states. One spell sets a state, and another one uses it up for a stronger effect.

| State | What it does alone | What uses it up |
| --- | --- | --- |
| Wet | Nothing | Ice freezes twice as long, lightning jumps twice as far |
| Burning | Damage for 3 seconds | Wind spreads it to everything close by |
| Frozen | Cannot move | A heavy blow shatters the ice for double damage |
| Poisoned | Damage for 6 seconds, stacks up to five times | Fire makes the poison explode |
| Bound | Cannot walk, can still bite | Earth pulls it down and stuns it |
| Marked | Takes 40% more damage | Soul spells do their full effect |
| Drunk | Staggers and misses one attack in three | Fire lights the wine, and it burns twice as long |

### Binding

Binding keeps an enemy in place so that the next spell cannot miss. A bound enemy cannot walk, but it can still bite, so keep your distance.

- **What binds.** Chains from Buddha’s Five Fingers (8), vines from Vine Snare (43) and roots from World Tree Roots (47). You should always see what is holding the enemy.
- **What to do next.** Tathagata Palm (9) hits a bound enemy for certain, Thorn Rain (44) hurts it every second, and earth spells pull it down and stun it.
- **What ends it.** The time runs out, an earth spell uses it up, or Purifying Light (77) removes it.

### Rules for all of them

- **Tap or hold.** Any spell from Foundation up can be held like the Qi Palm. Holding gives more size, time or targets.
- **More qi, smoother art.** Cheap spells stay chunky and pixelated. Costly ones are smooth and leave marks on the ground.
- **Walls matter.** Spells stop at walls unless their text says otherwise.
- **Higher realms shrug off stuns.** A stun lasts only a quarter as long on a target two realms above you, and does nothing to one three or more realms above you.
- **Townspeople are never hurt.** They run, stare, clap or call the guards.
- **Beasts react.** Fire scares wolves, light confuses foxes and noise draws tigers.

In the lists below, the spells are numbered 1 to 122 in the order you read them. Spells 1, 2, 16 and 90 are new. The game still uses its old numbers, so match spells by name when you build them, also in saved games. Realms are the ones in the game now. Qi costs are new and higher: each old cost grew as much as the qi bar grows from Mortal to the spell’s realm.

## Two new signature spells

These two are what high realms are for. Neither exists in the game yet.

### 1 Nascent Soul Wandering (Soul & Mind, Nascent Soul, 204 qi)

Your soul climbs out of your body as a small glowing child of golden light, and you play as that child.

**Leaving.** You sit down cross-legged. The sound goes dull, the colours fade to blue and silver, and the view rises out of your own head. When you turn around, you see your body sitting there with closed eyes. A thin silver thread joins the two of you.

**Being a soul.**

- You fly in any direction, at twice running speed.
- You pass through houses, trees and hills. Talismans, formations and shrines stop you with a ripple of light.
- Living things glow. The colour shows their realm, and you see them through walls. Guardians look like bonfires.
- Townspeople cannot see you. Children, dogs and moon foxes can, and they stare.
- You cannot open doors, pick things up or trade.
- You can cast only Soul & Mind spells, and they cost half.

**The price.** Wandering uses 5% of your full qi every second, and the thread reaches 400 metres. Near its end it hums and turns red. If something hits your body, you hear your own heartbeat and have three seconds before you are pulled back.

**Coming back.** Press F, and you race home along the thread in under a second. You wake with a gasp and a short burst of qi that pushes nearby beasts away.

**If the body falls.** Once per real day, the soul survives a deadly hit to the body. You drift for ten seconds and must reach your body again. If you do, you stand up with one HP and lose a tenth of your gathered qi. This follows the lore: a Nascent Soul survives bodily destruction once, at great cost.

**How it grows.**

| Realm | What changes |
| --- | --- |
| Nascent Soul | A child of light, 400 metres of thread |
| Mahayana | The soul opens its eyes. It can enter a normal beast and steer it for 20 seconds |
| Ascension | The soul is as large as you are, the thread has no end, and the soul can cast every spell |

**Needs from Astra:** the soul child in eight directions, your body sitting in meditation, the silver thread.

### 2 Dharma Form (Palm & Fist, Golden Core, 130 qi)

Your qi rises behind you as a giant figure of light that copies everything you do.

**Calling it.** Hold F. Light runs up out of the ground behind you, first as an outline, then as a full figure. The camera pulls back behind you for two seconds, so you see how small you are in front of it. Then you are back in your own eyes, with its glow and its shadow falling over the ground ahead.

**What it does while it stands.**

- Every strike you make is repeated half a second later by a huge hand coming past your side, with twice the reach.
- It takes hits for you. Each hit makes a crack of light in it, and after five cracks it shatters.
- Normal beasts of a lower realm run away. Guardians roar and come closer.
- Townspeople kneel or hide, and they talk about it later.
- It uses 4% of your full qi every second. Press F twice quickly to end it with one last blow that uses up the whole figure.

**How it grows.** The realm decides how much of the figure you can hold.

| Realm | The figure |
| --- | --- |
| Golden Core | Two arms and a head, 8 metres tall |
| Nascent Soul | The upper body, 15 metres, with its own face |
| Mahayana | The whole body, 25 metres. It turns its head to follow enemies |
| Ascension | 40 metres, seen from the next town. It strikes once by itself every five seconds |

**Who stands behind you.** The figure comes from the school you know the most spells of. Two players will not have the same one.

| School | Figure | Its last blow |
| --- | --- | --- |
| Palm & Fist | A monk with a hundred arms | All the palms fall at once |
| Sword Qi | A faceless swordsman | One cut from left to right across the whole view |
| Fire | A general in burning armour | Stamps, and the ground burns in a ring |
| Water & Ice | A woman with rivers for sleeves | A wave that leaves everything wet and frozen |
| Wood | An old man grown out of a tree | Roots burst out all around |
| Poison | A veiled woman with a snake around her arms | Breathes out a purple cloud that poisons everything in it |
| Earth & Metal | A temple guardian of bronze | Drops its fist like a hammer |
| Wind & Lightning | A drummer with a ring of drums | Nine drumbeats, nine lightning strikes |
| Movement | A crane-winged dancer | Carries you 60 metres forward |
| Healing | A physician with a gourd | Heals you fully |
| Seals | A judge with a brush | Writes one character, and everything it covers is bound |
| Soul & Mind | Your own face, with closed eyes | Opens its eyes, and everything it sees is stunned |
| Demonic | A horned shadow, too thin | Swallows the weakest enemy whole |
| Celestial | A figure made of stars | The stars fall |
| Everyday | A giant innkeeper with a broom | Sweeps every enemy away, unharmed |

**The two together.** If you leave your body while the Dharma Form stands, it guards the body and strikes whatever comes near. At Mahayana this is the strongest thing a player can do.

**Needs from Astra:** your character from behind, one figure to start with (the monk), and two large hands.

## Palm & Fist

This school is about weight. You see your own hands, and every hit pushes something.

### 3 Qi Palm (Mortal, 8 qi)

**Look:** It stays as it is: a glowing handprint that grows while you hold F.\
**Does:** A quick tap or a charged giant palm.\
**Trick:** A full palm leaves a handprint on walls and in the ground for a minute. Other palm spells do more damage to anything standing in that print.

### 4 Iron Palm (Body Tempering, 19 qi)

**Look:** Your hand turns dark grey and shiny up to the elbow. No light flies out at all.\
**Does:** One heavy blow within 3 metres that throws the target back 8 metres.\
**Trick:** A beast that hits a wall, tree or rock on its way takes the same damage again.

### 5 Cotton Palm (Body Tempering, 23 qi)

**Look:** Slow, soft circles with both hands, with white threads of qi drifting between them.\
**Does:** For two seconds you catch the next hit instead of taking it.\
**Trick:** The caught force stays in your palms. Your next strike within eight seconds gives it back, reinforced with your qi.

### 6 Mountain-Splitting Palm (Qi Condensation, 32 qi)

**Look:** You chop straight down. A crack runs forward through the ground, with stones jumping out of it.\
**Does:** A line 20 metres long that follows the hills and hits everything standing on it.\
**Trick:** The crack stays open for four seconds, and beasts walk around it.

### 7 River-Diverting Palm (Qi Condensation, 36 qi)

**Look:** You sweep your arm sideways, and the air bends like water around a stone.\
**Does:** Everything flying at you curves away in the direction you swept.\
**Trick:** Sweep at the right moment and the shots curve into another enemy.

### 8 Buddha’s Five Fingers (Foundation, 52 qi)

**Look:** Five stone pillars shaped like fingers rise around the target. Chains shoot out of the fingertips and wrap around it.\
**Does:** The chains bind it for five seconds while the fingers begin to close, then the fingers squeeze.\
**Trick:** The pillars are real. You can jump onto them, and other beasts cannot get in.

### 9 Tathagata Palm (Foundation, 56 qi)

**Look:** A shadow in the shape of a hand appears on the ground. A golden palm as big as a house drops from the clouds.\
**Does:** Heavy damage to everything in the shadow after one second.\
**Trick:** Bound and frozen targets cannot leave the shadow, so set it up first.

### 10 Empty Fist (Foundation, 62 qi)

**Look:** Nothing. You punch the air, there is silence, and then the target’s back bulges outward.\
**Does:** Hits at any distance up to 30 metres, with no shot to see or dodge.\
**Trick:** It ignores shells, guards and armour, so it is made for turtles.

### 11 Hundred-Step Fist (Golden Core, 86 qi)

**Look:** A ring of pressed air shoots out, and grass and dust are pulled along behind it.\
**Does:** The farther it flies, the harder it hits, up to three times as hard at 100 metres.\
**Trick:** Point blank it is weak. It turns you into a sniper.

### 12 Heart-Shattering Fist (Golden Core, 94 qi)

**Look:** Two fingers touch the target’s body, and a small heart monitor opens at the bottom of the view. A red line runs across it with the target’s real heartbeat: a small bump, a sharp spike up and down, a softer bump, then flat until the next beat. Your own beat runs over it in pale gold. Every spike beeps.\
**Does:** A quick minigame of four seconds at most. Make your gold line match the red one, and the target’s heart gives way.\
**Trick:** The heart speeds up when the target is hurt or angry. Tap a calm beast that has not seen you, and its beat is slow and easy to match.

**The minigame.** Time does not stop. The target keeps fighting, and you can still walk and dodge. Your view stays locked on it, so the mouse is free to shape your line:

- **Mouse wheel:** the distance between the beeps
- **Mouse up and down:** the height of the spike
- **Mouse left and right:** the width of the spike

Each part that fits turns green and clicks into place, so you never have to hold all three at once. Press F to strike early with what you have.

| Parts that match | What happens |
| --- | --- |
| None | The beat jumps back into your own arm: no damage, and you lose five HP |
| One | A light blow |
| Two | A heavy blow, and the target is stunned for two seconds |
| All three | Both lines beat once together, then go flat. The full blow lands from inside, with a four-second stun |

Every kind of beast has its own heartbeat. A deer’s is fast and small, and a boar’s is slow and tall, so players learn them over time. A guardian’s changes once in the middle of the game. Being hit makes your gold line shake for a moment, but does not end the game.

**It needs touch.** Your fingers must reach the body itself, so a qi barrier stops this spell completely. If the target has one up, your fingers slide off it and the minigame does not open. Break the barrier first. If one goes up during the minigame, the contact breaks and the game ends with no damage to anyone.

### 13 Dragon-Tiger Fist (Golden Core, 99 qi)

**Look:** Your left hand glows blue like a dragon, your right one orange like a tiger.\
**Does:** Taps go left, right, left. Dragon hits reach far and pull the target in. Tiger hits are close and knock it down.\
**Trick:** Six hits without a miss make both animals leap out together.

### 14 Drunken Fist Qi (Nascent Soul, 139 qi)

**Look:** The view sways, and your shadow falls in the wrong direction.\
**Does:** For six seconds every attack on you misses, and you stagger a few steps out of its way.\
**Trick:** Each miss makes you strike back by yourself. The drunker you are, the longer it lasts.

**Drunkenness.** A status effect with three levels, shown as one, two or three small wine cups. Each cup of wine raises it by one, and so does each cast of this spell. One level wears off every minute.

| Level | What it does to you | What this spell does |
| --- | --- | --- |
| Sober | Nothing | Lasts six seconds |
| Tipsy | The view sways a little | Lasts nine seconds |
| Drunk | You drift to the side when you walk, and aimed spells swing off target | Lasts 12 seconds, and your strikes make the enemy drunk too |
| Blind drunk | You see double, and you stumble when you run | Lasts 15 seconds and strikes back twice. When it ends, you pass out for three seconds |

**Side effects.** Being drunk also costs you something outside this spell, and each level keeps the effects of the one before:

- **Tipsy:** your qi comes back 10% slower.
- **Drunk:** one spell in five fizzles. It uses its qi, and only a hiccup comes out. You cannot meditate.
- **Blind drunk:** beasts hear you from twice as far, and shopkeepers refuse to trade with you.
- **Hangover:** after being blind drunk, your full qi is 10% lower for five minutes once you are sober. Only Drunkard’s Sobering Palm (122) removes it.

A drunk enemy staggers, misses one attack in three and sometimes hits its own friends. Drunkard’s Sobering Palm (122) and Purifying Light (77) clear all levels at once.

### 15 Thousand Hands Guanyin (Nascent Soul, 146 qi)

**Look:** Golden arms open behind you like a peacock’s tail.\
**Does:** Hold F and the arms strike one after the other, faster and faster, at everything in front of you.\
**Trick:** Let go early and the remaining arms fold around you as a shield.

## Sword Qi

This school is about lines and timing. Swords stay in the world after they are thrown, and you can call them back.

**To be reworked.** The sword spells will change once talisman making is in the game, so do not build this section yet.

**Real swords and qi swords.** Spells 18, 20, 25 and 26 use a real sword, so you must carry one, on your back or hidden with spell 16. Without it they are grey in the menu. The other spells make their blades out of qi and work with empty hands.

### 16 Universe in the Sleeve (Foundation, 40 qi)

**Look:** You slide a sword into your sleeve, and it keeps going until it is gone. For a moment you can see a small dark sky inside the cloth.\
**Does:** Hides a real sword in a space nobody else can see. It stays there until you need it, and taking it out is free.\
**Trick:** Sword spells can use it straight from the sleeve. Flying Sword (18) then shoots out of the empty air beside you, and the first hit on an enemy who thought you had no weapon does double damage.

You can hide one sword at Foundation, three at Golden Core, nine at Nascent Soul, 49 at Mahayana and 100 at Ascension. Guards and other cultivators see an unarmed traveller. Only Soul Search (95) and Heavenly Eye (96) can find what is inside.

### 17 Sword Qi Thread (Body Tempering, 11 qi)

**Look:** A hair-thin white line flashes from your fingers to the crosshair and is gone.\
**Does:** Hits at once and goes through every enemy in the line.\
**Trick:** Draw the mouse sideways while tapping, and the thread becomes a cut across the whole view.

### 18 Flying Sword (Qi Condensation, 20 qi)

**Look:** A real sword leaves your back and flies with a ribbon of light behind it.\
**Does:** While you hold F, it follows your crosshair around corners and through groups.\
**Trick:** Let go and it sticks where it is. Tap again and it flies home, cutting everything on its way.

**Needs a sword.** You must carry a real sword, and that sword is the one that flies. Without one, the spell is grey in the menu and cannot be cast. A better sword hits harder. While it is stuck somewhere, you do not have it, so call it back or walk over and pick it up. Carry more than one, and each cast sends the next.

### 19 Sword Light Split (Qi Condensation, 26 qi)

**Look:** One blade of light splits into three, then nine, the farther it flies.\
**Does:** Weak and narrow up close, wide at a distance.\
**Trick:** Other sword spells leave swords stuck in the ground: your own from Flying Sword (18), or qi swords from Sword Domain (24). When a blade of light hits one of them, it breaks into three new blades that shoot out of the sword in random directions. So stick a sword in the ground near a group first, then shoot this spell at that sword.

### 20 Ten Thousand Swords Return to Origin (Foundation, 40 qi)

**Look:** Every sword you have left lying around shakes, rises and turns its tip toward you.\
**Does:** They all fly back at the same time and hit whatever stands between.\
**Trick:** Plan it. Ten swords in a ring around a guardian all go through it.

**Needs a sword.** At least one real sword of yours must be out in the world to call back. Qi swords left by Sword Domain (24) fly along with it.

### 21 Azure Crane Sword Song (Foundation, 48 qi)

**Look:** A blue crane made of blades circles above you and sings one clear note.\
**Does:** For ten seconds it dives at whatever you hit last.\
**Trick:** Hit in time with the notes and the crane dives twice.

### 22 Falling Leaf Sword (Golden Core, 73 qi)

**Look:** Autumn leaves drift slowly down all around you. Each one is a small blade.\
**Does:** They hang in the air for eight seconds and cut anything that walks through.\
**Trick:** Any wind spell blows all of them outward like a storm of knives.

### 23 Heart Sword (Golden Core, 83 qi)

**Look:** You close your eyes and the screen goes dark. Only living hearts can be seen, as small lights.\
**Does:** Choose one, and a sword of qi appears inside it. Walls do not matter.\
**Trick:** It is a spell for ambushes. Hide first, because you are helpless while you cast it.

**What it does to you.** Your own heart is open while you look for theirs:

- **While casting:** you stand still and blind for four seconds, and every hit on you does double damage. A hit also breaks the spell, and the qi is lost.
- **Afterwards:** your heart aches for eight seconds. You walk at half speed, cannot cast anything, and no qi comes back.
- **If you miss:** when the target dies or gets away before the sword appears, the sword appears in you instead and takes ten HP.

### 24 Sword Domain (Nascent Soul, 119 qi)

**Look:** Hundreds of qi swords stand in the ground around you like a graveyard, 17.5 metres in every direction.\
**Does:** For ten seconds, every enemy step inside draws a cut.\
**Trick:** The swords stay behind when it ends, ready for spell 20.

### 25 One Sword Breaks Ten Thousand Laws (Nascent Soul, 133 qi)

**Look:** One slow, plain cut. Everything magical in its way tears like paper.\
**Does:** Ends shields, zones, summons and curses in a wide arc, and hits their owner for each one.\
**Trick:** It also cuts your own spells. Cutting your own Sword Domain makes all its swords explode.

**Needs a sword.** You make the cut with the real sword you carry. A better one cuts wider.

### 26 Nameless Sword (Mahayana, 189 qi)

**Look:** You draw your sword, and it turns rusty and loses all its light. The sound stops.\
**Does:** One cut that cannot be blocked. The less qi you have left, the stronger it is.\
**Trick:** Used as the very last thing in an empty pool, it does four times the damage.

**Needs a sword.** Any real sword works, and here a cheap one is as good as a famous one. The rust is gone after the cut.

**What it does to you.** A cut this strong goes through the one who makes it too:

- **Injury:** you lose 15 HP at once. If you have 15 or fewer, you are left with one.
- **Sealed realm:** for ten minutes you drop one whole realm. From Mahayana you fall to Nascent Soul, and from Ascension to Mahayana. Your qi bar and both kinds of health shrink to that realm, and spells above it are grey in the menu. Nameless Sword stays locked for the whole time too, whatever your realm.
- **Coming back:** your realm returns by itself when the time is up. You lose none of the qi you have gathered, but you cannot break through to a new realm until then.

## Fire

Fire spreads. Grass, oil and poison catch, water puts it out, and every fire lights up the night around it.

### 27 Ember Palm (Body Tempering, 11 qi)

**Look:** Your palm glows like coal, with cracks of orange between the fingers.\
**Does:** A touch within three metres that sets the target burning.\
**Trick:** Touch the ground instead and you leave a small campfire. Beasts keep away from it, and meditating beside it gives a little more qi.

### 28 Fireball Talisman (Qi Condensation, 21 qi)

**Look:** You flick a paper slip. It flutters, catches fire and becomes a ball that drops in an arc.\
**Does:** Explodes where it lands and leaves burning ground for five seconds.\
**Trick:** Throw it high and it lands behind walls.

### 29 Flame Serpent (Qi Condensation, 29 qi)

**Look:** A snake of fire slides over the ground, following every bump, with its head raised.\
**Does:** It hunts the nearest enemy, coils around it and holds it in place for two seconds. The snake glows brighter and brighter, and only then does it burst into flame and set the enemy burning.\
**Trick:** When its prey dies, it moves on to the next one, a little longer each time.

### 30 Vermilion Bird Wings (Foundation, 48 qi)

**Look:** Two wings of red flame open at the edges of your view.\
**Does:** For six seconds you run faster and glide when you jump. You leave a trail of qi behind you, which stays until the spell ends. Nobody can see it without Qi Sight (90), not even you. With Qi Sight it glows red.\
**Trick:** Cross your own trail to close the loop. The line flares up into a wall of fire, so nothing inside can get out. One second later a burning bird rises from the middle and sets everything in the loop on fire. A small loop burns hotter, and a big one catches more.

### 31 Nine Suns True Fire (Golden Core, 73 qi)

**Look:** Nine small suns circle around you, and night turns to day.\
**Does:** Enemies who come close are burned. Each tap sends one sun at the crosshair.\
**Trick:** At the end, all the suns you have left join into one big sun that falls.

### 32 Phoenix Rebirth Flame (Nascent Soul, 204 qi)

**Look:** A single red feather floats in the corner of your view for 30 seconds.\
**Does:** If you would fall in that time, you turn to ash. Then you rise again in a pillar of fire that burns and stuns everything around.\
**Trick:** The hotter the fight, the better. Every burning enemy nearby gives back five HP.

**What it does to you.** Rising again burns up your cultivation for three minutes. You are a Mortal for that time: your qi bar and both kinds of health shrink to match, and spells above Mortal are grey in the menu. Then your realm returns by itself, with all the qi you had gathered.

### 33 Burning Heaven Furnace (Nascent Soul, 129 qi)

**Look:** A bronze furnace drops from the sky and lands over the target with a clang.\
**Does:** It locks in everything within five metres and gets hotter for four seconds, then bursts.\
**Trick:** Beast cores dropped inside melt into one core of the next realm. Three become one.

### 34 Ashes to Ashes (Mahayana, 189 qi)

**Look:** No flame. The target turns grey from the edges, and pieces of it blow away.\
**Does:** Damage that grows every second until you look away.\
**Trick:** Something that ends this way leaves an ash shape standing. Touch it for a burst of qi.

## Water & Ice

Water prepares and ice finishes. Everything here is stronger beside a river, a lake or the sea.

### 35 Water Arrow (Body Tempering, 11 qi)

**Look:** You pull a long drop of water out of the air like a bowstring and let it go.\
**Does:** Flies fast in a slight arc and makes the target wet.\
**Trick:** Standing in water, you shoot three at once for the same qi.

### 36 Mist Step Veil (Qi Condensation, 21 qi per step)

**Look:** You burst into fog and your hands and sleeves trail off into white wisps as you walk.\
**Does:** Press F to turn it on, and again to turn it off. While it is on, every step you take is a mist step and costs qi. It ends by itself when you cannot pay for the next one. Each step leaves a cloud of mist that enemies cannot see through for six seconds.\
**Trick:** Your first hit out of the mist is a surprise and does double damage.

### 37 River Dragon Coil (Qi Condensation, 29 qi)

**Look:** A dragon of water rises out of the ground, or out of a river if one is near.\
**Does:** It wraps around the target, holds it for five seconds and leaves it wet.\
**Trick:** Called at a river, it is twice as large and drags the target into the water.

### 38 Frost Palm (Foundation, 48 qi)

**Look:** White breath, frost flowers growing over the edges of the view, a blue hand.\
**Does:** Freezes what it touches. Wet targets freeze twice as long.\
**Trick:** Touch water and it becomes an ice path you can walk across.

### 39 Thousand Ice Needles (Golden Core, 73 qi)

**Look:** Needles form in the air around you and wait, trembling.\
**Does:** Hold F to grow more of them, up to forty. Release to fire them all at the crosshair, up to 30 metres away.\
**Trick:** Ten needles in one target freeze it solid.

### 40 Frozen River Seal (Nascent Soul, 112 qi)

**Look:** A river of water rushes forward from your feet, rises into a wave at its far end and freezes solid.\
**Does:** Everything it reaches is stuck in the ice up to the waist. The ice stays for ten seconds, and the frozen wave at the end is a wall.\
**Trick:** You can slide along the flat part of the ice at double speed.

### 41 Black Tortoise Shell (Nascent Soul, 129 qi)

**Look:** Dark six-sided plates of ice close around you, with a snake moving between them.\
**Does:** Takes five hits. The snake bites whoever broke a plate.\
**Trick:** Stand still, and the shell heals one plate every three seconds.

### 42 Absolute Zero Domain (Mahayana, 189 qi)

**Look:** All colour leaves the world within 40 metres. Falling leaves and arrows stop in the air.\
**Does:** Everything except you freezes for eight seconds.\
**Trick:** Hits during those seconds do not show. They all land together when the cold ends.

## Wood

This school is patient. You plant things, wait, and let the place fight for you.

### 43 Vine Snare (Body Tempering, 11 qi)

**Look:** You throw a seed. Where it lands, green vines whip up.\
**Does:** The seed waits in the ground for a minute and grabs the first enemy that comes near.\
**Trick:** Up to five seeds can wait at once, so you can prepare a path before a fight.

### 44 Thorn Rain (Qi Condensation, 21 qi)

**Look:** A bramble shoots up, bursts and rains thorns over an area.\
**Does:** Light damage, and thorns stay on the ground. Enemies walking over them slow down.\
**Trick:** Bound enemies pull against the thorns and are hurt again every second.

### 45 Healing Spring Palm (Qi Condensation, 29 qi)

**Look:** You press your palm to the ground, and a small spring bubbles up with moss around it.\
**Does:** Standing in it heals five HP every three seconds, for 15 seconds.\
**Trick:** Beasts are healed too. A healed deer or moon fox stops being afraid of you.

### 46 Hundred Flowers Bloom (Foundation, 48 qi)

**Look:** Flowers open in a wave around you, in the colours of the province you are in.\
**Does:** Heals you a little. Petals fly up and cut enemies.\
**Trick:** Every flower that something steps on heals you a bit more, so stay in the meadow.

### 47 World Tree Roots (Mahayana, 189 qi)

**Look:** The ground breaks open in a circle around you, and roots as thick as houses rise. The light of a huge tree shines around the outside of the circle for a moment.\
**Does:** Binds everything inside the circle, which has a radius of 25 metres, and lifts it off the ground.\
**Trick:** The roots stay for a minute. You can climb them to reach roofs and cliffs.

## Poison

This school weakens. Poison, curses and decay wear an enemy down until it can no longer fight back.

### 48 Poison Mist Palm (Golden Core, 73 qi)

**Look:** A purple hand opens, and thick mist rolls out of it along the ground.\
**Does:** The mist flows downhill and poisons everything it touches.\
**Trick:** Any fire lights the whole cloud at once.

### 49 Five Poisons Heart Sutra (Nascent Soul, 112 qi)

**Look:** A snake, a scorpion, a centipede, a toad and a spider of green light walk around you.\
**Does:** Each of your next five hits sends one of them. Each adds a different weakness: slow, blind, weak, thirsty, bound.\
**Trick:** All five on one target make its heart stop for a moment, and it falls over stunned. If it has less than a quarter of its HP left, or is three or more realms below you, its heart never starts again and it dies.

### 50 Withering Touch (Nascent Soul, 129 qi)

**Look:** Your hand turns grey, and grass dies under your steps.\
**Does:** Drains life while you hold on. The target shrinks and you get younger, straighter and stronger.\
**Trick:** Touching a tree gives back qi, but the tree is dead for the rest of the day.

## Earth & Metal

This school changes the ground itself and lets you stand still while others break against you.

### 51 Stone Skin (Body Tempering, 11 qi)

**Look:** Grey plates grow over your hands and crack when you are hit.\
**Does:** Stops two hits, but you walk slower.\
**Trick:** The breaking stones fly outward and hurt whoever hit you.

### 52 Earth Spike (Qi Condensation, 21 qi)

**Look:** The ground at the crosshair bulges, then a spear of rock shoots up.\
**Does:** Damage from below that throws the target into the air.\
**Trick:** Aim it under your own feet to be launched onto a roof.

### 53 Iron Shirt (Qi Condensation, 29 qi)

**Look:** You breathe in deeply, and a dull metal shine runs over your arms.\
**Does:** For eight seconds, hits do half damage and cannot push or stop you.\
**Trick:** Breathing in just before a hit turns it into no damage at all.\
**Breathing:** Casting the spell is the breath. Press F and you breathe in, and the eight seconds begin. Press it just before a hit lands, and that hit is blocked completely.

### 54 Golden Bell Cover (Foundation, 48 qi)

**Look:** A see-through golden bell drops over you. Old writing turns slowly around it.\
**Does:** Every hit rings the bell and sends a ring of sound back at the attacker. The bell breaks after ten hits.\
**Trick:** Strike the bell yourself from inside for one big ring that stuns everything near.

### 55 Mountain Press (Golden Core, 73 qi)

**Look:** A small mountain appears over the target, with pine trees on it.\
**Does:** Drops and pins the target for six seconds.\
**Trick:** Hold F to make the mountain bigger. It stays as a rock you can stand on.

### 56 Earthquake Stomp (Nascent Soul, 112 qi)

**Look:** You stamp. The ground moves in rings like water, and roof tiles rattle.\
**Does:** Three waves run outward. Each one knocks over everything that stands on the ground.\
**Trick:** Cast it while falling, and the higher you fell from, the stronger it is. You then send out only one wave instead of three.

### 57 Adamantine Body (Nascent Soul, 129 qi)

**Look:** You turn to clear diamond, and light breaks in you.\
**Does:** For five seconds nothing hurts you, and you cannot cast. You can still walk into things, and they fly.\
**Trick:** Beams and lightning that hit you split and go to the enemies around you.

### 58 City-Wall Palm (Mahayana, 189 qi)

**Look:** A piece of city wall, with towers and flags, rises from the ground where you push.\
**Does:** It slides forward 30 metres and pushes everything with it.\
**Trick:** Tap a second time to stop it. It then stays as a real wall for a minute.

## Wind & Lightning

Wind moves things, and lightning finds things. Both love height, rain and metal.

### 59 Wind Blade (Body Tempering, 11 qi)

**Look:** A thin, almost invisible crescent. You see it only by the grass it cuts. Each one is tilted a little differently, like a slash made by hand.\
**Does:** Fast, long range, and it passes through the first enemy into the next.\
**Trick:** Three in a row fly along the same path, and the third is twice as wide.

### 60 Gale Palm (Qi Condensation, 21 qi)

**Look:** Both palms push, and leaves, dust and hats fly forward.\
**Does:** A cone of wind that throws enemies back and carries fire, mist and leaves with it.\
**Trick:** Push downward in the air to jump a second time.

### 61 Tornado Step (Qi Condensation, 29 qi)

**Look:** You spin into a small whirlwind, and the view turns with you.\
**Does:** You move freely for three seconds, and small enemies are lifted off the ground behind you. Each realm above Qi Condensation adds one second.\
**Trick:** Pass through fire, and you become a fire tornado.

### 62 Thunder Palm (Foundation, 48 qi)

**Look:** Sparks crawl over your fingers. The hit lands a moment before the sound.\
**Does:** A short-range blow that jumps to three enemies nearby.\
**Trick:** Wet enemies pass it on to everything wet, however many there are.

### 63 Lightning Step (Golden Core, 73 qi)

**Look:** The world stops for one frame. You are a zigzag of light, and then you stand somewhere else.\
**Does:** Press F to stop time and walk your path, and press it again to blink along that path. The blink shocks everything on it.\
**Trick:** The path does not have to be straight. Wind it around walls and through a whole group, and one blink shocks them all.

**While time is stopped.** Everything freezes except you, and you walk freely wherever you like. Every step costs qi, and you cannot attack. When you press F again or run out of qi, the view jumps back to where you stood. Time stays stopped for about one more second, and then you blink at lightning speed along the exact path you walked.

### 64 Heavenly Tribulation Lightning (Nascent Soul, 112 qi)

**Look:** Black clouds gather over the target. You hear a low rumble.\
**Does:** Three bolts, one second apart, each stronger than the last. They hit whatever is highest under the cloud.\
**Trick:** If the highest thing is you, you are hit and it hurts you, but you also gain qi, as in a real tribulation.

### 65 Purple Lightning Divine Eye (Nascent Soul, 129 qi)

**Look:** A third eye opens, and the edges of the view turn violet.\
**Does:** Whatever you look at is shocked, as long as you keep looking.\
**Trick:** Look into the eyes of a beast from the front and it cannot move at all.

### 66 Storm Domain (Mahayana, 189 qi)

**Look:** Rain, wind and thunder in a circle 40 metres wide, moving with you.\
**Does:** Everything inside becomes wet, and lightning strikes the nearest enemy every two seconds.\
**Trick:** All your lightning spells cost half while it rains.

## Movement / Qinggong

This is how you cross the map in style. Movement spells matter most outside of fights.

### 67 Light Body Technique (Body Tempering, 11 qi)

**Look:** Your steps stop making a sound, and your sleeves lift.\
**Does:** For ten seconds you run faster, jump higher and take no fall damage.\
**Trick:** Beasts do not hear you, so you can walk up to a deer.

### 68 Grass-Floating Step (Qi Condensation, 21 qi)

**Look:** You run on the tips of the grass. The blades bend and spring back.\
**Does:** You float just above the ground for eight seconds, over thorns, fire and traps.\
**Trick:** Each jump from a tree, rock or roof gives you another two seconds.

### 69 Water-Walking Step (Qi Condensation, 29 qi)

**Look:** Rings spread on the water under each step.\
**Does:** You run across rivers, lakes and the sea for 20 seconds. Stopping makes you sink.\
**Trick:** With the current you are much faster, most of all in rapids.

### 70 Cloud Ladder (Foundation, 48 qi)

**Look:** Small clouds appear under your feet, one at the top of each jump.\
**Does:** You climb by jumping, up to nine times in a row. At the highest point of each jump, a cloud appears under your feet and catches you, and you jump again from there. Each cloud lasts three seconds.\
**Trick:** The clouds are solid. Stand on the ninth and fight from above.

### 71 Phantom Step (Golden Core, 73 qi)

**Look:** You move so fast that three grey copies of you are left standing.\
**Does:** A quick dash of 12 metres. Enemies attack the copies first.\
**Trick:** Press the key again and time stops for three seconds, or until you choose a copy. Look at one and press F to change places with it. If you choose none, you stay where you are.

### 72 Shrinking Earth (Nascent Soul, 112 qi)

**Look:** The land folds toward you like cloth. You take one step, and it unfolds behind you.\
**Does:** One step carries you 150 metres in the direction you look, over hills and rivers.\
**Trick:** Hold F to fold more land, up to a kilometre at Ascension.

### 73 Instant Transmission (Nascent Soul, 129 qi)

**Look:** You put two fingers to your forehead, and the world flickers.\
**Does:** Takes you to a mark you placed earlier, in any province. You can keep three marks.\
**Trick:** Place one beside a guardian and come back when you are ready for it.

### 74 Void Walk (Mahayana, 189 qi)

**Look:** You open a black tear in the air and step in. Inside, the world is a white drawing on black.\
**Does:** Press F to step in, and again to step out. While you are inside, you walk through walls and enemies, and nothing can touch you. Every step costs qi, and it ends by itself when you cannot pay for the next one.\
**Trick:** Whatever you pass through is torn a little when you step out again.

## Healing & Support

Healing should be something you do, not a button that fills a bar. These spells work on people and beasts too, and later on companions.

### 75 Qi Transfusion (Body Tempering, free)

**Look:** A warm stream runs between your hands and what you touch.\
**Does:** Gives 35 qi back to you. Aimed at someone, it gives them your qi instead.\
**Trick:** Give qi to a tired townsperson and they remember you.

### 76 Bone-Setting Palm (Qi Condensation, 23 qi)

**Look:** You grip your own arm. There is a crack and a hiss.\
**Does:** Heals ten HP, but the view shakes for a second.\
**Trick:** On an enemy it does the opposite and makes its next attack weaker.

### 77 Purifying Light (Foundation, 40 qi)

**Look:** A white lotus opens at your feet, and dark specks burn away.\
**Does:** Removes poison, fire, curses and binding from everyone in the light.\
**Trick:** Each thing it removes becomes a spark that flies at the enemy who caused it. The higher your realm, the farther it flies, up to a kilometre at Ascension.

### 78 Spring Rain Revival (Golden Core, 68 qi)

**Look:** Soft green rain falls for ten seconds, and dead grass turns green again.\
**Does:** Heals slowly in a wide area and makes everything wet.\
**Trick:** The rain also heals trees killed by Withering Touch.

### 79 Nine Needles of Resurrection (Golden Core, 156 qi)

**Look:** Nine golden needles float in a circle around you.\
**Does:** Press F again to use up one needle and heal five HP. Each needle you keep stops one hit by itself.\
**Trick:** Keep the last one. It brings you back once from a deadly hit.

### 80 Life-Extending Palm (Nascent Soul, 126 qi)

**Look:** Your heartbeat becomes a slow drum, and green lines run up your arms.\
**Does:** For 20 seconds you have 30 more HP than your limit.\
**Trick:** While it lasts, your own strikes heal you.

### 81 Rebirth Nirvana (Mahayana, 264 qi)

**Look:** You sit down in the air and close like a flower bud.\
**Does:** Three seconds without moving, then you open again with full HP, full SP, full qi and no waiting times.\
**Trick:** If you are struck while closed, you open early and give the damage back to everyone around you.

## Seals, Talismans & Formations

\#will be reworked#

Paper, ink and patterns on the ground. This school fits your idea of making your own talismans, so each of these can later become a talisman the player draws.

### 82 Immobilize Talisman (Body Tempering, 11 qi)

**Look:** A yellow slip slaps onto the target’s forehead, and it stops in the middle of a step.\
**Does:** Holds it completely still until it is hit, or for five seconds.\
**Trick:** Walk past guards or beasts without a fight.

### 83 Explosive Talisman (Qi Condensation, 21 qi)

**Look:** A red slip with burning edges. It sticks to walls, trees, the ground or a beast.\
**Does:** Explodes when you press F again, or when an enemy comes near.\
**Trick:** Up to six can wait. They set each other off, one after the other.

### 84 Spirit-Sealing Talisman (Qi Condensation, 29 qi)

**Look:** Chains of ink run from the slip around the target’s body.\
**Does:** For eight seconds it cannot use its special attack.\
**Trick:** On a guardian, it puts out the five lights around it. Its strikes do half damage until they return.

### 85 Eight Trigrams Formation (Foundation, 48 qi)

**Look:** Eight signs light up on the ground in a ring, with you in the middle.\
**Does:** Each sign you step on gives its own help for ten seconds: fire, water, wind, thunder, earth, mountain, lake or heaven.\
**Trick:** Walk all eight in the right order and the whole ring explodes outward.

### 86 Five Elements Lock (Golden Core, 73 qi)

**Look:** Five stones in five colours circle around the target and close like a lock.\
**Does:** Holds everything inside. Hitting it with an element opens one stone and doubles that hit.\
**Trick:** Five different elements open it completely for one huge blast.

### 87 Heaven-Sealing Formation (Nascent Soul, 112 qi)

**Look:** Four pillars of light rise far apart, and a lid of writing closes over them.\
**Does:** Nobody can leave or enter for 15 seconds, in a square 40 metres wide. No enemy can blink.\
**Trick:** You choose where the pillars stand by casting it while running.

### 88 Soul-Binding Chain (Nascent Soul, 129 qi)

**Look:** A chain of pale light links two targets, heart to heart.\
**Does:** What hurts one hurts the other, for ten seconds.\
**Trick:** Bind a guardian to a deer. Or bind a guardian to yourself, if you are very sure.

### 89 Karma Seal (Mahayana, 189 qi)

**Look:** A wheel appears over the enemy and turns once for every wound it gave you.\
**Does:** Gives back everything it did to you in this fight, all at once.\
**Trick:** Beasts that never hurt you take no damage at all. They bow and leave.

## Making your own talismans

You open a sheet of paper and draw on it freely with the mouse. The game reads the signs you drew and builds a spell out of them. There is no list to choose from: what you draw is what you get.

### How a talisman is read

Every talisman has one form, one or two elements, and any changes you add. The form says how the spell moves, the element says what it does, and the changes adjust it. You can draw them in any order.

| Form | How to draw it | What the spell does |
| --- | --- | --- |
| Line | Three upright lines side by side, the middle one longest | Flies straight and goes through enemies |
| Fan | Three lines spreading up from one point, with a curved line across their tops | Spreads out in front of you |
| Curve | Three crescents, one inside the other | Flies in a curve, around corners |
| Circle | Three circles, one inside the other | Bursts out around you |
| Wall | A square with a flat line across the middle and a short upright line above it, like bricks | Stands up as a wall |
| Trap | A triangle with a short line sticking out of each corner | Lies on the ground and waits for an enemy |
| Fall | An arrow pointing down, with a flat line across its top end | Comes down from the sky |
| Spiral | A spiral with three short lines around it, pointing inward | Pulls enemies in to one point |
| Sword | A long upright line with a short line across it near the top and a small circle on the top end | Becomes a spirit sword in your hand |
| Rain | A flat line with three short lines hanging from it | Many small drops fall over a wide area |
| Cage | A square with three upright bars inside | Closes around one enemy and locks it in |
| Shield | A circle with a cross inside | Surrounds you, moves with you and stops hits |
| Chain | Three small circles in a row, touching each other | Links up to three enemies, and what hurts one hurts them all |
| Gate | Two upright lines with two flat lines across the top | Stands as a gate, and your spells that fly through it take on its element |
| Beast | A circle with two ears on top and a tail below | Becomes a spirit animal that hunts by itself |

| Element | How to draw it | What it does |
| --- | --- | --- |
| Fire | A pointed flame with a smaller flame inside it and a short line on each side | Burning |
| Water | Three wavy lines, one above the other | Wet |
| Ice | A star of three crossed lines | Frozen |
| Lightning | A Z with a short slanted line on each side | Jumps to enemies close by |
| Wood | An upright trunk with two branches going up and two roots going down | Bound |
| Earth | Three pointed peaks side by side, standing on a flat line | Heavy hit that knocks down |
| Wind | A loop, like a ribbon | Pushes away |
| Poison | An X with a small circle above it, like a skull and bones | Poisoned |

| Change | How to draw it | What it changes |
| --- | --- | --- |
| More | One small dot for each | One more of the spell, up to five |
| Longer | A line under everything | Lasts twice as long |
| Stronger | The form drawn twice | Twice the damage |
| Return | A hook at the end of the form | Comes back to you and hits again |

Fifteen forms with one or two of the eight elements already make 540 different spells, before any changes.

### Drawing instructions

1. Open the paper and choose your ink. Hold the left mouse button to draw, and let go to lift the brush.
2. Draw the form first, large and in the middle of the paper.
3. Wait one second. The form glows, which means the game has read it.
4. Draw the element inside the form or beside it, about a third of its size. Wait again.
5. Add changes last, at the edge of the paper.
6. Check what the game read beside each sign, then press the red seal to finish.

These are the strokes for each sign. The order is only a help, because the game reads the finished shape.

| Form | Stroke by stroke |
| --- | --- |
| Line | 1. Short line on the left, downward. 2. Long line in the middle. 3. Short line on the right. |
| Fan | Start at the bottom each time. 1. Up to the left. 2. Straight up. 3. Up to the right. 4. A curve across the three tops. |
| Curve | 1. A large crescent. 2. A smaller one inside it. 3. The smallest inside that. |
| Circle | 1. A large circle. 2. A smaller one inside. 3. The smallest in the middle. |
| Wall | 1. A square. 2. A flat line across its middle. 3. A short upright line in the top half. |
| Trap | 1. A triangle. 2. to 4. A short line outward from each corner. |
| Fall | 1. A long line downward. 2. The arrow tip, as a V at the bottom. 3. A flat line across the top. |
| Spiral | 1. A spiral, from the outside to the middle. 2. to 4. Three short lines around it, pointing in. |
| Sword | 1. A long upright line. 2. A short line across it near the top. 3. A small circle on the top end. |
| Rain | 1. A flat line. 2. to 4. Three short lines hanging down from it. |
| Cage | 1. A square. 2. to 4. Three upright bars inside it. |
| Shield | 1. A circle. 2. An upright line inside it. 3. A flat line across that. |
| Chain | 1. to 3. Three small circles from left to right, each touching the last. |
| Gate | 1. The left post. 2. The right post. 3. A long flat line across the top. 4. A shorter one just below it. |
| Beast | 1. A circle. 2. The left ear. 3. The right ear. 4. A tail below. |

| Element | Stroke by stroke |
| --- | --- |
| Fire | 1. A large pointed flame. 2. A small flame inside it. 3. A short line on the left. 4. A short line on the right. |
| Water | 1. to 3. Three wavy lines from top to bottom. |
| Ice | 1. An upright line. 2. A slanted line through its middle. 3. A line slanted the other way. |
| Lightning | 1. A Z without lifting the brush. 2. A short slanted line on the left. 3. One on the right. |
| Wood | 1. The trunk, downward. 2. and 3. Two branches going up. 4. and 5. Two roots going down. |
| Earth | 1. to 3. Three pointed peaks from left to right. 4. A flat line under them. |
| Wind | 1. One loop without lifting the brush, like a ribbon. |
| Poison | 1. A slanted line. 2. A line across it to make an X. 3. A small circle above. |

### Talisman books

The game does not show you the signs by itself. You find the drawing instructions in books, with a picture of every stroke.

| Book | Where you find it | What it teaches |
| --- | --- | --- |
| Talisman Primer | At every bookseller, for 500 copper | Line, Fan, Circle, Wall and Trap. Fire, Water, Wood and Earth. More and Longer |
| Book of Hidden Signs | Booksellers in big towns, for 5 silver | Curve, Fall, Spiral, Rain and Shield. Ice, Lightning, Wind and Poison. Stronger and Return |
| Loose old pages | Left behind by guardians and hidden in old places, one sign on each | Sword, Cage, Chain, Gate and Beast |

- A book you own can lie open beside the paper while you draw.
- You do not have to own the book. A sign you remember, or draw right by luck, works too. The game then writes it into your talisman book as your own discovery.

### Some examples

- **Fan and fire:** a wave of fire.
- **Trap, poison and fire:** a trap that poisons and then sets the poison on fire, so it explodes.
- **Spiral, water and lightning:** pulls a group together, makes them wet, and lets the lightning jump through all of them.
- **Fall, ice and three dots:** four blocks of ice fall from the sky.
- **Wall and wood:** a wall of thorns.

### The spirit sword

**Look:** You hold the talisman between your fingers, and a see-through blade of qi grows around it. The paper glows inside the sword, in the colour of its element.\
**Does:** You swing the talisman, and the spirit sword swings with it. It lasts for one minute, and its element goes into every cut: fire makes a burning blade, and ice makes one that freezes.\
**Trick:** It counts as a real sword, so you can cast every sword spell that needs one without carrying one.

### How well you draw matters

| Your drawing | The talisman |
| --- | --- |
| Very close to the sign | Full strength, and it glows gold |
| Good enough to read | Weaker the further off it is, down to half strength |
| One sign cannot be read | Works, but it is wild: the direction or size is a little random |
| No form or no element can be read | The paper burns, and you lose the paper, the ink and the qi |

Before you finish, the game shows the three most likely matches beside each sign, for example “Fire 84%, Wood 41%, Earth 22%”. The closest one is already chosen, and you can click another if you meant that one. The match of the sign you choose sets the strength. You can wipe one sign and draw it again.

### Paper, ink and qi

- **Qi goes in while you draw.** Each sign takes 10% of your full qi. Using the finished talisman is free.
- **Paper** sets how much it can hold. Plain paper takes three signs, and better paper takes more.
- **Ink** makes it stronger. Beast blood works as ink, and blood from a higher realm is better.
- **Your realm** sets how many signs you can control: two at Body Tempering, and one more with each realm, up to eight at Ascension. Dots count as signs too.

### Keeping what you made

Give the talisman a name, and it goes into your own talisman book. You can copy it from there for the same paper, ink and qi without drawing it again, with the quality of your best drawing. Finished talismans show up in the spell menu (Q) with your drawing as their picture, and F uses one.

### How the game recognizes the signs

For whoever builds it: turn each sign into 32 evenly spaced points, scale it to the same size, and compare it with stored examples of every sign. Show the three closest matches. This is known as a point-cloud recognizer, and it does not care in which order or direction the lines were drawn. Do not turn the drawing, because the direction matters: an arrow pointing down is Fall. Lines drawn close together and within a second belong to the same sign.

## Soul & Mind

These spells work on what a mind sees and wants. They do little damage and make others do the work. The damage they do goes to SP, not HP. Nascent Soul Wandering (1) belongs here too.

### 90 Qi Sight (Qi Condensation, 0.5 qi per second)

**Look:** The world turns dark and quiet, and all qi begins to glow. Living things shine, and spells and barriers have clear edges.\
**Does:** Press F to turn it on, and again to turn it off. While it is on, you see qi that is hidden from normal eyes, such as the trail of Vermilion Bird Wings (30), Vine Snare seeds (43) and talismans waiting to explode (83). It ends by itself when you run out of qi.\
**Trick:** The brighter someone glows, the higher their realm, so you can tell who is hiding their strength. It does not see through walls. That takes Heavenly Eye (96).

### 91 Soul Shock (Qi Condensation, 14 qi)

**Look:** A ring of silence spreads from your forehead, and the target’s outline slips sideways for a moment.\
**Does:** Interrupts whatever it was about to do.\
**Trick:** Used in the very last moment of an attack, it stuns for three seconds.

### 92 Dream Invasion (Foundation, 30 qi)

**Look:** The target falls asleep, and a small bubble above it shows what it dreams of.\
**Does:** It sleeps for ten seconds, or until something hits it.\
**Trick:** The dream shows something true: where its den is, or what it guards.

### 93 Memory Erasure Palm (Foundation, 40 qi)

**Look:** A gentle tap on the forehead. White petals fall out of its ears.\
**Does:** It forgets you exist and walks home.\
**Trick:** Works on townspeople too, for example after a theft. The guards may still remember.

### 94 Heart Demon Illusion (Golden Core, 68 qi)

**Look:** The target sees its worst fear, and you see it faintly too.\
**Does:** It attacks the empty air, its friends or its own shadow for eight seconds.\
**Trick:** On another cultivator, the fear has your face.

### 95 Soul Search (Nascent Soul, 109 qi)

**Look:** A thread of light runs from its head to your hand, with pictures moving along it.\
**Does:** Marks it for 30 seconds. You see its HP, SP, realm, weakness and the cores it carries.\
**Trick:** Used on a beaten guardian, it shows on your map where the nearest other one is.

### 96 Heavenly Eye (Nascent Soul, 126 qi)

**Look:** Your view leaves your body and floats through the air like an eye.\
**Does:** For ten seconds, you fly the eye freely in any direction while your body stands still. Living things, hidden things and qi veins glow through the hills.\
**Trick:** Every spell can be aimed through this eye, over walls.

### 97 Past-Life Vision (Mahayana, 189 qi)

**Look:** The world turns the colour of old paper and slows down. Grey people from long ago walk through the streets.\
**Does:** Everything except you is five times slower for five seconds.\
**Trick:** The grey people walk to things that matter: old graves, hidden doors, lost treasures.

## Demonic / Forbidden

These spells are stronger than others of their realm, and each one takes something from you. The price is always shown before you pay it.

### 98 Blood Burning Art (Body Tempering, 11 qi)

**Look:** Your veins glow red, and red steam rises from your hands.\
**Does:** For ten seconds all your damage is doubled.\
**Trick:** The price is five HP every three seconds. Cast again to stop early.

### 99 Corpse Puppet Control (Qi Condensation, 21 qi)

**Look:** Black threads run from your fingers to a dead beast. It stands up wrong.\
**Does:** It fights for you for 20 seconds with its old strength.\
**Trick:** The price is its drops: the body falls to dust. A dead guardian works too, for eight seconds.

### 100 Soul Devouring (Qi Condensation, 29 qi)

**Look:** You breathe in, and a pale shape is pulled out of the target’s mouth.\
**Does:** Drains SP and qi. A weak enemy is swallowed whole.\
**Trick:** The price is a voice. For a minute the swallowed beast whispers, and other beasts hear it and come.

### 101 Heavenly Demon Disintegration (Foundation, 48 qi)

**Look:** You break into a hundred red crows.\
**Does:** Damages everything around you, and you come together again where you look.\
**Trick:** The price is half of the HP you have. The more you give, the bigger the blast(charge).

### 102 Borrowed Blood Sutra (Golden Core, 73 qi)

**Look:** Red drops fly from every wounded enemy into your open hand.\
**Does:** Heals you fully if there is enough blood around.\
**Trick:** It is borrowed. After a minute you lose half of it again, unless you have won another fight.

### 103 Stolen Names Curse (Nascent Soul, 112 qi)

**Look:** You write in the air, and the name above the target fades away letter by letter.\
**Does:** With no name it has no realm. For 15 seconds it is as weak as a mortal beast.\
**Trick:** The price is your own name. For 5 minutes townspeople do not know you, and shops will not trade.

### 104 Returning Dead Ledger (Nascent Soul, 204 qi)

**Look:** A black book opens by itself and turns its pages to an empty line.\
**Does:** Write yourself in. If you fall in the next minute, something else nearby dies in your place.\
**Trick:** The price is choice. The book picks who, and it prefers what is closest. It never takes townspeople.

### 105 Unjust Heaven Palm (Mahayana, 189 qi)

**Look:** The sky goes red. A black palm with an eye in the middle comes down.\
**Does:** Damage as large as all the health you have lost, times five.\
**Trick:** The price is heaven’s attention. A tribulation bolt comes for you ten seconds later.

## Celestial / Ascension-tier

Each of these should change the sky. A player far away should be able to see that somebody cast one.

### 106 Starlight Palm (Nascent Soul, 78 qi)

**Look:** You point up, and one star answers. A thin beam comes down where you look.\
**Does:** It burns a line on the ground and follows your crosshair for three seconds.\
**Trick:** At night it is free of clouds and twice as strong.

### 107 Moon-Kissed Soul Rose Bloom (Nascent Soul, 95 qi)

**Look:** A silver rose as tall as a house opens in moonlight.\
**Does:** Heals you while you stand under it, and enemies who smell it fall asleep.\
**Trick:** It closes when the sun rises. Planted at dusk, it can last the whole night.

### 108 Celestial Meridian Awakening (Mahayana, free)

**Look:** Lines of stars light up along your arms, and a pattern of the same stars shines in the sky.\
**Does:** Fills 90 qi. For ten seconds your next spells cost nothing.\
**Trick:** Once a day only. The stars go out one by one, so you can see how long you have.

### 109 Nine Heavens Thunder (Mahayana, 167 qi)

**Look:** Nine rings of cloud open above each other, and lightning falls through all of them.\
**Does:** Nine bolts. Each looks for a new enemy, and the ninth hits all of them.\
**Trick:** With only one enemy near, some hit you back.

### 110 Ascension Gate Opening (Mahayana, 185 qi)

**Look:** A white gate stands in the sky with light behind it. Its doors open slowly.\
**Does:** Everything in front of it is pulled up into the light, and weak beasts do not come back.\
**Trick:** Walk through it yourself, and it takes you to any town you have visited.

### 111 Heaven’s Audit (Mahayana, 207 qi)

**Look:** A huge scroll unrolls across the sky, and an unseen brush writes on it.\
**Does:** Everything around is judged. Enemies lose their shields and help, and take damage for each beast core they carry.\
**Trick:** You are judged too. Your forbidden spells rest for a minute and you take damage as well.

### 112 Breaking the Sky (Ascension, 312 qi)

**Look:** You punch upward. The sky cracks like glass, and pieces of it fall with stars still on them.\
**Does:** Sky pieces rain down over 60 metres for five seconds.\
**Trick:** The hole stays until morning. Under it, qi doesn’t come back.

### 113 Beyond the Nine Heavens (Ascension, 342 qi)

**Look:** The ground, the hills and the towns disappear. You and your enemies stand on black water full of stars.\
**Does:** For 15 seconds you fight there. You fly, and no spell needs to rest.\
**Trick:** Whatever is beaten there leaves a small star in the real sky. Players can count their victories at night.

## Everyday / Utility

Small magic that makes the world feel lived in. These should be used in towns, on roads and in quests more than in fights.

### 114 Dust-Cleaning Art (Mortal, 9 qi)

**Look:** A small wind runs over your clothes, and dust flies off in the light.\
**Does:** Cleans you, floors and old writing on stones.\
**Trick:** Clean travellers get friendlier greetings. Some dusty walls hide pictures and doors.

### 115 Fire-Lighting Finger (Mortal, 13 qi)

**Look:** You snap your fingers, and a flame stands on the tip like a candle.\
**Does:** Lights lamps, campfires and incense, and gives you light in the dark.\
**Trick:** It also lights poison mist and oil, from a safe distance if you flick it.

### 116 Water-Condensing Palm (Body Tempering, free)

**Look:** Drops gather out of the air into your cupped hands.\
**Does:** Gives back 25 qi when you drink it.\
**Trick:** Pour it out instead to put out fire or make something wet.

### 117 Voice Transmission (Body Tempering, 26 qi)

**Look:** Your lips do not move. A ripple in the air travels to where you look.\
**Does:** Your voice speaks from that spot, and beasts go there to look.\
**Trick:** Talk to someone behind a wall or on a roof, or warn a shopkeeper secretly.

### 118 Night Vision Eyes (Body Tempering, 31 qi)

**Look:** Your pupils go wide, and night becomes silver and blue.\
**Does:** You see clearly in the dark for a minute. Eyes of beasts shine from far away.\
**Trick:** Looking at fire or lightning blinds you for a second(bright spot of light).

### 119 Breath-Holding Art (Body Tempering, free)

**Look:** Sound becomes dull, and you hear only your heart.\
**Does:** Gives back 20 qi, and for 30 seconds beasts cannot smell you.\
**Trick:** Poison mist does nothing to you, and you can walk along the bottom of a river.

### 120 Weight-Reducing Talisman (Qi Condensation, 51 qi)

**Look:** You stick a slip on something, and it lifts a hand’s width off the ground.\
**Does:** On yourself, longer jumps and slower falls for 20 seconds.\
**Trick:** On a boar, the next push sends it over the hills.

### 121 Spirit Beast Taming Whistle (Qi Condensation, 59 qi)

**Look:** A soft two-note whistle, and rings of warm light.\
**Does:** Beasts of your realm or lower stop fighting for 15 seconds and come closer.\
**Trick:** Feed one a beast core while it is calm and it follows you until the next day.

### 122 Drunkard’s Sobering Palm (Qi Condensation, 65 qi)

**Look:** A slap. The view shakes, clears, and birds can be heard again.\
**Does:** Removes everything bad from you or from the person you slap.\
**Trick:** In a tavern, a sobered drunk often tells you a secret. Sometimes he just slaps back.

## Build order

Many spells share the same parts, so the parts come first. Each step below can be its own pull request.

1. **States.** Wet, Burning, Frozen, Poisoned, Bound, Marked and Drunk on every beast, with a small sign that shows them. After this, spells can work together.
2. **Things that stay.** Zones on the ground, solid clouds and walls, and swords and talismans that wait where you left them.
3. **One school from start to finish.** Sword Qi is the best test, because spells 18, 19, 20 and 24 all use the same swords.
4. **The two new signature spells.** Dharma Form first, since it needs only one big figure. Nascent Soul Wandering next, because the player has to exist in two places at once.
5. **Fire, water, lightning, wood and poison.** These use the states the most.
6. **Earth, movement, healing and talismans.**
7. **Soul, demonic and everyday.** These need beasts and townspeople to react in new ways.
8. **Celestial.** Last, because these change the sky and need everything else to work.

Some tricks need parts the game does not have yet: beasts that follow you, townspeople who remember you, theft and guards, taverns with wine and secrets, and hidden doors. Those spells can be built with their main effect first and get the trick later.

**To make later: attribute qi.** The game has only one kind of qi now. Fire, water, wind and other kinds of qi should be added later. The world bible already describes how the qi of different places feels, so that is a good place to start.

Art for Astra, in the order it is needed:

- seven small state signs
- a flying sword and a standing sword
- the Dharma Form figure for each school
- the small glowing infant soul, and the player’s sitting body
- the creatures: crane, serpent, river dragon, tortoise and the five poisons
- talisman slips in yellow, red and white
- the big objects: furnace, bell, mountain, city wall and sky gate
