@tool
extends TileMapLayer

# Broad, authored patches follow furnishing zones; no per-frame or random noise.
const LIGHT_PATCHES: Array[Rect2i] = [
	Rect2i(7, 3, 5, 3), Rect2i(2, 6, 3, 2),
	Rect2i(18, 2, 5, 4), Rect2i(25, 4, 3, 3),
	Rect2i(19, 10, 7, 3), Rect2i(16, 13, 3, 2),
	Rect2i(5, 10, 5, 3), Rect2i(10, 9, 3, 2),
]
const WORN_PATCHES: Array[Rect2i] = [
	Rect2i(9, 5, 3, 2), Rect2i(3, 2, 3, 2),
	Rect2i(23, 3, 4, 2), Rect2i(22, 6, 3, 2),
	Rect2i(22, 10, 3, 2), Rect2i(17, 12, 3, 2),
	Rect2i(3, 12, 3, 2), Rect2i(9, 13, 3, 2),
]


func _ready() -> void:
	for cell: Vector2i in get_used_cells():
		var atlas: Vector2i = get_cell_atlas_coords(cell)
		if atlas.x < 0 or atlas.x > 3:
			continue
		atlas.y = 0
		for patch: Rect2i in LIGHT_PATCHES:
			if patch.has_point(cell):
				atlas.y = 1
		for patch: Rect2i in WORN_PATCHES:
			if patch.has_point(cell):
				atlas.y = 2
		set_cell(cell, get_cell_source_id(cell), atlas)
