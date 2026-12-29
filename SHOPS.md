# Trading in the standalone map

Press **Tab** to enter player mode. Look near the town plaza for colored awnings and shop signs. Stand by the front counter and press **E** when prompted.

- **Up / Down** selects an item.
- **B** buys one and **S** sells one for 60% of the listed price, rounded down.
- **E** or **Esc** returns to the street.

Every settlement has a blacksmith, clothing shop and pawnshop. Small settlements have five shops, medium towns seven, big cities ten and capitals all twelve. Other merchants buy back their own wares. Pawnshops also accept any goods you carry.

Press **I** to see what you carry and which shops buy it.

## Beast materials

A beaten spirit beast leaves its material on the ground: one piece, two from Foundation Establishment and three from Mahayana. Beasts above the Mortal realm also leave a beast core. Higher realms give more valuable cores. Walk over the pieces to pick them up. They disappear after four minutes, and the same beast needs ten minutes to grow a new core.

| Kind | Who buys it |
|---|---|
| Pelts | Clothing shop, pawnshop |
| Bones and scales | Blacksmith, pawnshop |
| Beast cores | Apothecary, jeweler, pawnshop |

Items and prices are in `scripts/items.gd`. The [sprite index](assets/items/README.md) lists the artwork used in shops, inventory and ground loot.

## Limits

The standalone map starts each session with 100 silver. Items and currency reset on restart. Goods currently support trading only. No equipment, consumable effects or interiors are included.
