# Editing interaction and pickup areas (Godot 4.7)

## Player interaction radius
Open `Stage1.tscn`, `Stage2.tscn`, or `Stage3.tscn` in the Scene dock. Expand `Player > InteractionArea > CollisionShape2D`. Its CircleShape2D radius is set to 52 px (reduced from 76). To change how close the player needs to stand before nearby objects show the prompt, select this CollisionShape2D and adjust the CircleShape2D **Radius** in Inspector > Shape. The node is present and editable in all three stage scenes.

## Collectible pickup zones
Collectible Area2D nodes live under `WorldObjects`, named by item, such as `CopperWire_01`, `AlloyParts_01`, `MedicalPatch_02`, and `EnergyCell_01`. Expand any pickup node and select `CollisionShape2D`. The shared CircleShape2D is smaller (18 px). The pickup node's own scale still adjusts its local size; edit the CollisionShape2D or Area2D scale for an individual item.

## Free stage select
The Level Select buttons for Stage 1, Stage 2, and Stage 3 are all enabled from the start. They no longer require completing previous stages.

## Parser fix
The Stage 2 and Stage 3 prompt HBoxContainer alignment uses `BoxContainer.ALIGNMENT_CENTER`, which matches the container's enum type and avoids the previous parser error.
