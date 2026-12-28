Copy NP_Patch directly into res:// in a Godot 4 project.
Use crate_stack_wide.png on the crate Sprite3D with the existing pixel size.
If your code forces a fixed width, increase the displayed width by 15.6% instead.
The new PNG is 74 x 72. The old one was 64 x 72.

Instance WallTest.tscn outside the house, away from other geometry.
If solid, try plaster_wall.tres as Material Override on ONE wall mesh.
Use a duplicate mesh instance if you want to keep your old settings.
If it stays transparent, check instance Transparency (0), runtime fades,
and whether the mesh actually has faces. If it disappears only from one side,
inspect face winding and culling. Use the opaque materials only on solid surfaces.

VillageHouse.tscn is a visual exterior for comparison, with a painted door,
no interior or collision, and unshaded materials to isolate lighting issues.
The origin is at ground level. The front faces +Z. Materials are double-sided.
