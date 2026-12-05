extends Node3D

# drag the files into these slots in the Inspector
@export var wall_scene: PackedScene
@export var corner_scene: PackedScene
@export var tsplit_scene: PackedScene
@export var doorway_scene: PackedScene
@export var floor_stone_scene: PackedScene
@export var floor_wood_scene: PackedScene
@export var ceiling_scene: PackedScene

# height of the ceiling tiles
var ceiling_height = 4.0

# the middle of the hall, every piece is copied to the opposite side of it
var center_x = 6.0
var center_z = 8.0

# each wall piece is: [type, x, z, rotation]
var pieces = [
	# top room back wall
	["wall", 0, -16, 0],
	["wall", 4, -16, 0],
	["wall", 8, -16, 0],
	["wall", 12, -16, 0],
	# top room corners
	["corner", -4, -16, 90],
	["corner", 16, -16, 0],
	# top room left wall
	["wall", -4, -12, 90],
	["wall", -4, -8, 90],
	["wall", -4, -4, 90],
	# top room right wall
	["wall", 16, -12, 270],
	["wall", 16, -8, 270],
	["wall", 16, -4, 270],
	# T pieces where the hall wall meets the room walls
	["tsplit", -4, 0, 90],
	["tsplit", 16, 0, 270],
	# doorway between the hall and the top room
	["doorway", 4, 0, 0],
]

# each floor area is: [type, first x, first z, tiles across, tiles deep]
var floors = [
	["stone", -2, -14, 5, 4],
]

# each light is: [x, z]
var lights = [
	[6, -8],
]

func _ready():
	# walls, and the same piece on the opposite side turned around
	for p in pieces:
		place_piece(p[0], p[1], p[2], p[3])
		place_piece(p[0], 2 * center_x - p[1], 2 * center_z - p[2], p[3] + 180)

	# floors and ceilings
	for f in floors:
		for i in range(f[3]):
			for j in range(f[4]):
				var x = f[1] + i * 4
				var z = f[2] + j * 4
				place_floor(f[0], x, z)
				place_floor(f[0], 2 * center_x - x, 2 * center_z - z)

	# lights
	for l in lights:
		place_light(l[0], l[1])
		place_light(2 * center_x - l[0], 2 * center_z - l[1])

func get_scene(kind):
	match kind:
		"wall":
			return wall_scene
		"corner":
			return corner_scene
		"tsplit":
			return tsplit_scene
		"doorway":
			return doorway_scene
		"stone":
			return floor_stone_scene
		"wood":
			return floor_wood_scene
	return null

func place_piece(kind, x, z, rot):
	var scene = get_scene(kind)
	if scene == null:
		print("Missing file for ", kind)
		return
	var piece = scene.instantiate()
	add_child(piece)
	piece.position = Vector3(x, 0, z)
	piece.rotation_degrees = Vector3(0, rot, 0)

func place_floor(kind, x, z):
	place_piece(kind, x, z, 0)
	# a ceiling tile above every floor tile
	if ceiling_scene != null:
		var tile = ceiling_scene.instantiate()
		add_child(tile)
		tile.position = Vector3(x, ceiling_height, z)

func place_light(x, z):
	var light = OmniLight3D.new()
	light.light_color = Color("ffb060")
	light.light_energy = 2.0
	light.omni_range = 8.0
	add_child(light)
	light.position = Vector3(x, 3, z)
