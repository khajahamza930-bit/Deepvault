extends Node3D

# drag ceiling.glb into this slot in the Inspector
@export var ceiling_scene: PackedScene

# each area is: first x, first z, tiles across, tiles deep
var areas = [
	[-2, 2, 5, 4],    # main hall
	[-14, 6, 3, 2],   # left room
	[18, 6, 3, 2],    # right room
]

func _ready():
	# stop if the ceiling model was not added
	if ceiling_scene == null:
		print("Put ceiling.glb in the Ceiling Scene slot")
		return

	for area in areas:
		for i in range(area[2]):
			for j in range(area[3]):
				var tile = ceiling_scene.instantiate()
				add_child(tile)
				# tiles are 4 units apart
				tile.position = Vector3(area[0] + i * 4, 0, area[1] + j * 4)
