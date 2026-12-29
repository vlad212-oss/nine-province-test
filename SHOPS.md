# Trading in the standalone map

Press **Tab** to enter player mode. Look near the town plaza for colored awnings and shop signs. Stand by the front counter and press **E** when prompted.

- **Up / Down** selects an item.
- **B** buys one and **S** sells one for 60% of the listed price, rounded down.
- **E** or **Esc** returns to the street.

Every settlement has a blacksmith, clothing shop and pawnshop. Small settlements have five shops, medium towns seven, big cities ten and capitals all twelve. Other merchants buy back their own wares. Pawnshops also accept any goods you carry.

Press **I** to see what you carry and which shops buy it.

## Money

| Money | Worth |
|---|---|
| 1 silver (s) | 1,000 copper (c) |
| 1 gold (g) | 100 silver |
| 1 low spirit stone | 100 gold |
| 1 middle spirit stone | 100 low |
| 1 high spirit stone | 100 middle |
| 1 peak spirit stone | 100 high |

A new game starts with 2 silver. Coins change into the next kind by themselves, so you never visit a money changer. In the code, all money is one whole number of copper. The rates are in `scripts/money.gd`, and all prices in `scripts/items.gd` are in copper.

## Saving

Money and items are saved after every trade and every pickup, in `user://nine_provinces_bag.cfg`. The save before it is kept with `.old` at the end and is used if the file is damaged. Delete both files to start over. Cultivation realm, stage and qi are saved the same way in `user://nine_provinces_cultivation.cfg`. Your place in the world is not saved.

## Beast materials

A beaten spirit beast leaves its material on the ground: one piece, two from Foundation Establishment and three from Mahayana. Beasts above the Mortal realm also leave a beast core. Higher realms give more valuable cores. Walk over the pieces to pick them up. They disappear after four minutes.

| Kind | Who buys it |
|---|---|
| Pelts | Clothing shop, pawnshop |
| Bones and scales | Blacksmith, pawnshop |
| Beast cores | Apothecary, jeweler, pawnshop |

Items and prices are in `scripts/items.gd`. The [sprite index](assets/items/README.md) lists the artwork used in shops, inventory and ground loot.

## Limits

Goods currently support trading only. No equipment, consumable effects or interiors are included.
