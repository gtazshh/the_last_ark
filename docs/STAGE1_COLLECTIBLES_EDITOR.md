# Stage 1 Collectibles — Editor Editing Guide

The eleven Stage 1 collectible items are now actual `Area2D` nodes in `scenes/Stage1.tscn`, under `Stage1 > WorldObjects`. They are no longer spawned from an array inside `stage1.gd`.

## Move an item
1. Open `scenes/Stage1.tscn`.
2. Expand `WorldObjects`.
3. Select a node such as `CopperWire_01`, `AlloyParts_02`, `MedicalPatch_01`, or `EnergyCell_01`.
4. Use the Move Tool (`W`) in the 2D viewport, or edit `Transform > Position` in Inspector.

## Change the size
- Select the parent item node (for example `CopperWire_01`) and change its `Transform > Scale`. This scales both the visible sprite and pickup collision area together.
- To change only the artwork size, expand the item node, select its `Sprite2D`, and change `Transform > Scale`.
- To change the pickup interaction radius, select `CollisionShape2D` and edit its `CircleShape2D` radius.

## Change item type / amount
Select the parent `Area2D` and edit `Item Id`, `Display Name`, and `Quantity` in Inspector. Current setup is 4 Copper Wire, 4 Alloy Parts, 2 Static Patch, and 1 Energy Cell (11 pickups).

Duplicate a node (Ctrl+D) to add another pickup; give it a unique name and choose the matching item properties and Sprite2D texture. If you add/remove pickups, update `TOTAL_PICKUPS` in `scripts/stage1.gd` to keep the exploration score calculation in sync.
