class_name Minimap
extends Control

# how many pixels one step of the dungeon takes on the map
const MAP_SCALE = 2.6
# the top-left corner of the area that the map shows (x and z in the dungeon)
const MAP_LEFT = -42.0
const MAP_TOP = -18.0
# the size of that area
const MAP_WIDTH = 96.0
const MAP_HEIGHT = 52.0
# zombies are only shown when they are this close to the player
const ZOMBIE_RANGE = 14.0

# every room and corridor is: Rect2(x, z, width, depth)
var rooms = [
	# the hall, the top room and the bottom room
	Rect2(-4, 0, 20, 16),
	Rect2(-4, -16, 20, 16),
	Rect2(-4, 16, 20, 16),
	# the two short corridors next to the hall
	Rect2(-16, 4, 12, 8),
	Rect2(16, 4, 12, 8),
	# the two big side rooms
	Rect2(-40, -2, 24, 20),
	Rect2(28, -2, 24, 20),
	# the four ring corridors, each one has a long and a short part
	Rect2(-36, -12, 32, 8),
	Rect2(-36, -12, 8, 10),
	Rect2(16, -12, 32, 8),
	Rect2(40, -12, 8, 10),
	Rect2(-36, 20, 32, 8),
	Rect2(-36, 18, 8, 10),
	Rect2(16, 20, 32, 8),
	Rect2(40, 18, 8, 10),
]

func _ready():
	# the size of the map on the screen
	custom_minimum_size = Vector2(MAP_WIDTH * MAP_SCALE, MAP_HEIGHT * MAP_SCALE)
	size = custom_minimum_size
	# the map must not block the mouse
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta):
	# draw the map again every frame
	if visible:
		queue_redraw()

func _unhandled_input(event):
	# the M key hides and shows the map
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			visible = not visible

# turns a place in the dungeon into a point on the map
func to_map(place):
	return Vector2((place.x - MAP_LEFT) * MAP_SCALE, (place.z - MAP_TOP) * MAP_SCALE)

func _draw():
	# a dark background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))

	# the rooms and corridors
	for room in rooms:
		var corner = to_map(Vector3(room.position.x, 0, room.position.y))
		var room_size = room.size * MAP_SCALE
		draw_rect(Rect2(corner, room_size), Color(0.35, 0.35, 0.42, 0.9))

	# Secret pressure plate marker
	var secret_spot = to_map(Vector3(-16.0, 0.0, 8.0))
	draw_circle(secret_spot, 7.0, Color(1.0, 0.65, 0.05, 0.95))
	draw_circle(secret_spot, 4.0, Color(0.12, 0.08, 0.02, 1.0))
	draw_string(
			ThemeDB.fallback_font,
			secret_spot + Vector2(9, 4),
			"OPEN DOOR",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			Color(1.0, 0.8, 0.3)
	)
	var main = get_tree().current_scene
	var player = main.player
	if player == null:
		return

	# zombies close to the player are red dots
	for zombie in get_tree().get_nodes_in_group("zombies"):
		var gap = zombie.global_position.distance_to(player.global_position)
		if gap < ZOMBIE_RANGE:
			draw_circle(to_map(zombie.global_position), 3.5, Color(0.9, 0.1, 0.1))

	# the player is a white dot with a line that shows where it looks
	var spot = to_map(player.global_position)
	var look = -player.global_transform.basis.z
	if main.camera != null:
		look = -main.camera.global_transform.basis.z
	var look_flat = Vector2(look.x, look.z).normalized()
	draw_line(spot, spot + look_flat * 12.0, Color(1, 1, 1), 2.0)
	draw_circle(spot, 4.0, Color(1, 1, 1))

	# a frame around the map
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.8, 0.85), false, 2.0)
