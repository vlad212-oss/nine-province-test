# Breakthroughs

Open the standalone map and press **C** in player or free-camera mode. The world pauses. Press **Enter** to attempt the displayed trial, or **Esc** to leave. A failed or abandoned attempt costs no progress.

Press **P** at the ready screen for practice. Use the left and right arrows to browse all 13 games. Press **Enter** to play or **V** on a major trial to preview its animation. Press **P** again at the ready or results screen to return to your saved path.

| Realm entered | Major trial | Animation | Stage game |
|---|---|---|---|
| Body Tempering | Iron marrow | Nine tempering waves | Rooted stance |
| Qi Condensation | Open the meridians | Spiraling qi | Silk current |
| Foundation Establishment | The still lake | Liquid foundation | Pour the foundation |
| Golden Core | Forge the sun | Core fusion | Twin furnaces |
| Nascent Soul | Echo of the self | Emerging spirit | Heart demon |
| Mahayana | The Great Vehicle | Rain-deflecting domain | Shelter the ferry |
| Ascension | Nine thunderbolts | Heavenly gate | Final crossing |

A major success enters the first stage of a realm. The next eight advances in each nine-layer realm use that realm's stage game. Foundation, Nascent Soul and Mahayana progress through Early, Middle, Late and Perfect. Golden Core uses Cracked, Whole and Radiant as sequential stages for this prototype. The complete path has 27 minor advances and seven major crossings.

Progress saves locally to `user://nine_provinces_cultivation.cfg` after a successful progression trial. Practice has no save effects. This prototype tracks cultivation separately from combat, travel, inventory and player stats.

Run `godot --headless --script tests/cultivation.gd` after importing the project to test progression using a separate test save.
