extends Node3D

# structure files, drag them into the slots in the Inspector
@export var wall_scene: PackedScene
@export var corner_scene: PackedScene
@export var tsplit_scene: PackedScene
@export var doorway_scene: PackedScene
@export var floor_stone_scene: PackedScene
@export var floor_wood_scene: PackedScene
@export var ceiling_scene: PackedScene
# the script that makes a light flicker
@export var flicker_script: Script
# all the decoration files go in this list, the script finds them by file name
@export var prop_scenes: Array[PackedScene] = []

# height of the ceiling tiles
var ceiling_height = 4.0

# the middle of the hall, pieces are copied around this point
var center_x = 6.0
var center_z = 8.0

# how high some things hang or sit, everything else stands on the floor
var heights = {
	"torch_mounted": 2.0,
	"banner_mounted": 2.0,
	"sword_shield": 2.0,
	"candles": 1.0,
	"plate_food": 1.0,
}

var props = {}

# each piece is: [type, x, z, rotation]
# these are placed once, and once more turned around the middle of the hall
var pieces = [
	# ---- top room walls ----
	["wall", 0, -16, 0],
	["wall", 4, -16, 0],
	["wall", 8, -16, 0],
	["wall", 12, -16, 0],
	["corner", -4, -16, 90],
	["corner", 16, -16, 0],
	["tsplit", -4, 0, 90],
	["tsplit", 16, 0, 270],
	["doorway", 4, 0, 0],

	# ---- top room decoration ----
	["torch_mounted", 0, -15.5, 0],
	["torch_mounted", 12, -15.5, 0],
	["banner_mounted", 3, -15.5, 0],
	["banner_mounted", 9, -15.5, 0],
	["sword_shield", 6, -15.5, 0],
	["chest_pickup", 6, -14.5, 0],
	["crates_stacked", -1.5, -13.5, 0],
	["crates_stacked", 13.5, -13.5, 0],
	["keg_decorated", -1.5, -10.5, 0],
	["keg_decorated", 13.5, -10.5, 0],
	["table_medium", 10, -7, 0],
	["chair", 10, -9, 0],
	["chair", 10, -5, 180],
	["candles", 9.5, -7, 0],
	["plate_food", 10.5, -7, 0],
	["barrel", -1, -3, 0],
	["barrel", 11.5, -3, 0],
	["barrel", 13.5, -3, 0],

	# ---- hall decoration ----
	["torch_mounted", 0, 0.5, 0],
	["torch_mounted", 12, 0.5, 0],
	["banner_mounted", 8, 0.5, 0],
	["crates_stacked", -1.5, 1.5, 0],
	["barrel", 14, 1.5, 0],

	# ---- big left room walls ----
	["corner", -40, 0, 90],
	["corner", -40, 16, 180],
	["corner", -16, 0, 0],
	["corner", -16, 16, 270],
	["wall", -40, 4, 90],
	["wall", -40, 8, 90],
	["wall", -40, 12, 90],
	["wall", -24, 0, 0],
	["wall", -20, 0, 0],
	["wall", -24, 16, 180],
	["wall", -20, 16, 180],
	["tsplit", -16, 4, 90],
	["doorway", -16, 8, 270],
	["tsplit", -16, 12, 90],

	# ---- big left room decoration ----
	["torch_mounted", -39.5, 2, 90],
	["torch_mounted", -39.5, 14, 90],
	["torch_mounted", -22, 0.5, 0],
	["torch_mounted", -22, 15.5, 180],
	["banner_mounted", -25, 0.5, 0],
	["banner_mounted", -19, 0.5, 0],
	["banner_mounted", -25, 15.5, 180],
	["banner_mounted", -19, 15.5, 180],
	["pillar", -32, 4, 0],
	["pillar", -24, 4, 0],
	["pillar", -32, 12, 0],
	["pillar", -24, 12, 0],
	["table_medium", -36, 8, 0],
	["chair", -36, 6, 0],
	["chair", -36, 10, 180],
	["candles", -36.5, 8, 0],
	["plate_food", -35.5, 8, 0],
	["barrel", -38.5, 1.5, 0],
	["barrel", -36.8, 1.2, 0],
	["barrel", -38.5, 14.5, 0],
	["crates_stacked", -38, 3.5, 0],
	["keg_decorated", -18, 1.5, 0],
	["keg_decorated", -18, 14.5, 0],
]

# the top left ring corridor, placed in 4 versions (all four corners)
var ring_pieces = [
	# north wall of the corridor
	["corner", -36, -12, 90],
	["wall", -32, -12, 0],
	["wall", -28, -12, 0],
	["wall", -24, -12, 0],
	["wall", -20, -12, 0],
	["wall", -16, -12, 0],
	["wall", -12, -12, 0],
	["wall", -8, -12, 0],
	# where the corridor meets the top room
	["tsplit", -4, -12, 270],
	["doorway", -4, -8, 90],
	["tsplit", -4, -4, 270],
	# south wall of the corridor
	["wall", -8, -4, 0],
	["wall", -12, -4, 0],
	["wall", -16, -4, 0],
	["wall", -20, -4, 0],
	["wall", -24, -4, 0],
	["corner", -28, -4, 90],
	# west end of the corridor
	["wall", -36, -8, 90],
	["wall", -36, -4, 90],
	# short passage into the big room
	["tsplit", -36, 0, 180],
	["doorway", -32, 0, 0],
	["tsplit", -28, 0, 180],

	# ---- ring corridor decoration ----
	["torch_mounted", -30, -11.5, 0],
	["torch_mounted", -20, -11.5, 0],
	["torch_mounted", -12, -4.5, 180],
	["torch_mounted", -35.5, -6, 90],
	["banner_mounted", -26, -11.5, 0],
	["banner_mounted", -16, -11.5, 0],
	["sword_shield", -17, -4.5, 180],
	["barrel", -30, -6, 0],
	["crates_stacked", -14, -9.5, 0],
	["keg_decorated", -22, -5.5, 0],
]

# each floor area is: [type, first x, first z, tiles across, tiles deep]
var floors = [
	["stone", -2, -14, 5, 4],
	["stone", -38, 2, 6, 4],
]

# ring floors, placed in 4 versions
var ring_floors = [
	["stone", -34, -10, 8, 2],
	["stone", -34, -2, 2, 1],
]

# each light is: [x, z]
var lights = [
	[6, -8],
	[-34, 8],
	[-22, 8],
]

# ring lights, placed in 4 versions
var ring_lights = [
	[-20, -8],
	[-32, -2],
]

# the 4 versions of a ring piece: [flip left-right, flip top-bottom]
var versions = [[false, false], [true, false], [false, true], [true, true]]

func _ready():
	# make a list of the decoration files, named by their file name
	for scene in prop_scenes:
		if scene != null:
			var scene_name = scene.resource_path.get_file().get_basename()
			props[scene_name] = scene

	# normal pieces: once, and once turned around the hall centre
	for p in pieces:
		place_piece(p[0], p[1], p[2], p[3])
		place_piece(p[0], 2 * center_x - p[1], 2 * center_z - p[2], p[3] + 180)

	# ring pieces: 4 versions
	for p in ring_pieces:
		for v in versions:
			place_version(p[0], p[1], p[2], p[3], v[0], v[1])

	# normal floors and ceilings
	for f in floors:
		for i in range(f[3]):
			for j in range(f[4]):
				var x = f[1] + i * 4
				var z = f[2] + j * 4
				place_floor(f[0], x, z)
				place_floor(f[0], 2 * center_x - x, 2 * center_z - z)

	# ring floors and ceilings: 4 versions
	for f in ring_floors:
		for i in range(f[3]):
			for j in range(f[4]):
				var x = f[1] + i * 4
				var z = f[2] + j * 4
				for v in versions:
					var new_x = x
					var new_z = z
					if v[0]:
						new_x = 2 * center_x - x
					if v[1]:
						new_z = 2 * center_z - z
					place_floor(f[0], new_x, new_z)

	# normal lights
	for l in lights:
		place_light(l[0], l[1])
		place_light(2 * center_x - l[0], 2 * center_z - l[1])

	# ring lights: 4 versions
	for l in ring_lights:
		for v in versions:
			var new_x = l[0]
			var new_z = l[1]
			if v[0]:
				new_x = 2 * center_x - l[0]
			if v[1]:
				new_z = 2 * center_z - l[1]
			place_light(new_x, new_z)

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
	# anything else is a decoration, found by its file name
	if props.has(kind):
		return props[kind]
	return null

# places a piece flipped left-right and/or top-bottom
func place_version(kind, x, z, rot, flip_x, flip_z):
	var new_x = x
	var new_z = z
	var new_rot = rot
	if flip_x:
		new_x = 2 * center_x - x
	if flip_z:
		new_z = 2 * center_z - z
	# flipping only one way changes the turn of the piece
	if flip_x != flip_z:
		new_rot = mirror_rot(kind, rot)
	# flipping top-bottom also turns it half a circle
	if flip_z:
		new_rot += 180
	place_piece(kind, new_x, new_z, new_rot)

func mirror_rot(kind, rot):
	if kind == "corner":
		return fposmod(90 - rot, 360)
	return fposmod(-rot, 360)

func place_piece(kind, x, z, rot):
	var scene = get_scene(kind)
	if scene == null:
		print("Missing file for ", kind)
		return
	# torches and banners hang on the wall, candles sit on tables
	var height = 0.0
	if heights.has(kind):
		height = heights[kind]
	var piece = scene.instantiate()
	add_child(piece)
	piece.position = Vector3(x, height, z)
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
	light.light_energy = 1.2
	light.omni_range = 6.0
	# attach the flicker script, if assigned
	if flicker_script != null:
		light.set_script(flicker_script)
	add_child(light)
	light.position = Vector3(x, 3, z)
