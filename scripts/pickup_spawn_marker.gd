@tool
extends Marker2D

## Editable spawn point for one collectible pickup in a stage scene.
## Move this Marker2D in the 2D editor to change where the item appears.
@export_enum("copper_wire", "alloy_parts", "static_patch", "energy_cell") var item_id: String = "copper_wire"
@export_range(1, 99, 1) var quantity: int = 1
