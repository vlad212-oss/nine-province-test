# Guardians of the Nine Provinces

Each of the 54 named natural places has a guardian in addition to the local wildlife. Look for five orbiting qi lights near the location marker. Guardians prefer safe ground within 110 m and can appear farther away where water, towns or steep slopes restrict placement.

Guardians use their location's highest realm, have about 7 to 20 times the health of an ordinary beast of their realm and fight back when struck. All guardians of a realm have the same health: 2,850 times the realm's multiplier in the [README](README.md#beast-realms), so 4,845 at Qi Condensation and 22,800 at Ascension. They drop a core of their realm. Defeating one starts the usual realm-based respawn timer, which continues when you leave the area during the session.

The three sprite sheets below follow the table in order, left to right, then top to bottom. Each guardian uses a single 96×96 pose with mirroring, movement and attack offsets. The ordinary nine species retain their eight-direction sheets.

![Heartland, riverlands and coast](assets/beasts/guardians/guardians0.png)
![Southern mountains, basin and desert](assets/beasts/guardians/guardians1.png)
![Steppe, north and iron hills](assets/beasts/guardians/guardians2.png)

| Location | Guardian | Form |
|---|---|---|
| Yellow Silt River | Siltback | Silt Dragon |
| Imperial Hunting Forest | Emperor's Shadow | Vermilion Lion |
| Apricot Plains | Apricot Crown | Bloom Qilin |
| Grand Canal | Lockkeeper | Canal Crab |
| Mount Song | Bronze Abbot | Monk Gibbon |
| Reedmere Lake | Reed Lantern | Reed Heron |
| Whispering Woods | Hollow Whisper | Dusk Lynx |
| Celestial Peak | Starfall | Star Dragon |
| Azure River | Azure Coil | River Kirin |
| Waterfall Lake | Cascade Shell | Cascade Newt |
| Moon-Petal Clearings | Petal Dancer | Moon Moth |
| Bamboo Sea | Bamboo Elder | Jade Mantis |
| Mirror Bay | Mirror Tide | Pearl Serpent |
| The Eastern Sea | Deep Current | Abyss Kraken |
| Coral Reefs | Coral Crown | Coral Lobster |
| Salt Pans | Salt Mirage | Salt Basilisk |
| Typhoon Coast | Stormhowl | Thunderbird |
| Island Sect Isles | Pearl Veil | Cloud Marten |
| Hundred Thousand Peaks | Cloudstripe | Mountain Ram |
| Valley of Returning Spring | Physician's Blessing | Healing Crane |
| Poison Marshes | Feverfang | Venom Toad |
| Canopy Jungle | Vine Shadow | Orchid Ape |
| Jade Ravine | Jade Thread | Jade Centipede |
| Hot Springs | Sulphur Shell | Steam Macaque |
| Sword Washing Pool | Swordscale | Blade Koi |
| The Sword Gate | Blade Warden | Winged Lion |
| Ladder of Ghosts | Ghoststep | Ghost Hound |
| The Throat | Gorgebreaker | Spineback |
| Rim Mountains | Iron Palm | Steel Eagle |
| Basin Tea Hills | Tea Blossom | Tea Pheasant |
| The Sandsea | Dune Walker | Sand Leviathan |
| City of Bells (ruin) | Last Bell | Bell Golem |
| Fire-Stone Dunes | Ember Coil | Ember Scorpion |
| Dry Riverbed | Dust Tusk | Bone Crocodile |
| Palm Oases | Oasis Keeper | Oasis Peacock |
| Glass Plain | Prism Tail | Prism Chameleon |
| The Steppe | Sky Hunter | Wind Stallion |
| Wolf Passes | Packfather | Twin Hound |
| Northern River | Icebound | Glacier Ox |
| Horse Grasslands | Windhoof | Sky Antelope |
| Beacon Hills | Beacon Flame | Flame Falcon |
| Border Pinewoods | Pine Sentinel | Pine Pangolin |
| The Snow Forest | Snowblind | Snow Leopard |
| White Silence Lake | Silent Moon | Moon Owl |
| Frozen River | Frost Current | Frost Otter |
| Ginseng Hollows | Rootkeeper | Ginseng Elder |
| Ice Falls | Glacier Fang | Ice Walrus |
| Thaw Meadows | First Thaw | Blossom Hare |
| The Red Hills | Cinder Tusk | Magma Rhino |
| Coal Seams | Coalheart | Coal Bear |
| The Iron Road | Chainbreaker | Iron Steed |
| Quenchwater Stream | Tempered Shell | Steel Monitor |
| Ember Pits | Ashen Tail | Ash Phoenix |
| Spirit Ore Veins | Stariron | Crystal Giant |

The roster lives in `assets/beasts/guardians.gd`. Run `godot --headless -s tests/guardians.gd` after import to check every location and respawn.
