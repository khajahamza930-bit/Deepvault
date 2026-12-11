extends Area3D

# these settings can be changed for each trap in the Inspector
@export var damage = 25          # damage to the player
@export var hidden_time = 2.5    # seconds the spikes stay hidden
@export var warning_time = 0.7   # seconds the plate glows red before the spikes rise
@export var up_time = 1.0        # seconds the spikes stay up

# how high the spike node is in each state, relative to the floor
const HIDDEN_Y = -0.85
const PEEK_Y = -0.65
const UP_Y = 0.0

var state = "hidden"
var timer = 0.0
var tween = null
var spikes = null
var plate_material = null

# the bodies that were already hurt in this round
var hurt = []

func _ready():
	# the area that notices who stands on the trap
	var shape = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(1.8, 1.0, 1.8)
	shape.shape = box
	shape.position = Vector3(0, 0.5, 0)
	add_child(shape)

	# the dark plate on the floor, it glows red as a warning
	var plate = MeshInstance3D.new()
	var plate_mesh = BoxMesh.new()
	plate_mesh.size = Vector3(2.0, 0.06, 2.0)
	plate_material = StandardMaterial3D.new()
	plate_material.albedo_color = Color(0.12, 0.12, 0.14)
	plate_material.emission_enabled = true
	plate_material.emission = Color(1.0, 0.1, 0.05)
	plate_material.emission_energy_multiplier = 0.0
	plate_mesh.material = plate_material
	plate.mesh = plate_mesh
	plate.position = Vector3(0, 0.03, 0)
	add_child(plate)

	# nine steel spikes in a 3 by 3 grid, they start hidden under the plate
	spikes = Node3D.new()
	spikes.position = Vector3(0, HIDDEN_Y, 0)
	add_child(spikes)
	var steel = StandardMaterial3D.new()
	steel.albedo_color = Color(0.7, 0.72, 0.78)
	steel.metallic = 0.8
	steel.roughness = 0.3
	for x in [-0.6, 0.0, 0.6]:
		for z in [-0.6, 0.0, 0.6]:
			var spike = MeshInstance3D.new()
			var cone = CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.09
			cone.height = 0.8
			cone.material = steel
			spike.mesh = cone
			spike.position = Vector3(x, 0.4, z)
			spikes.add_child(spike)

	# each trap starts at a different moment
	timer = randf_range(0.0, hidden_time)

	# connect only if it is not connected already
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta):
	timer -= delta
	if timer > 0:
		return

	if state == "hidden":
		# warning: the plate glows and the spike tips peek out
		state = "warning"
		timer = warning_time
		plate_material.emission_energy_multiplier = 2.0
		move_spikes(PEEK_Y, 0.2)
	elif state == "warning":
		# the spikes shoot up and hurt everyone on the plate
		state = "up"
		timer = up_time
		hurt.clear()
		plate_material.emission_energy_multiplier = 0.0
		move_spikes(UP_Y, 0.08)
		for body in get_overlapping_bodies():
			hurt_body(body)
	else:
		# the spikes sink back down
		state = "hidden"
		timer = hidden_time
		move_spikes(HIDDEN_Y, 0.4)

# moves the spikes to a new height in a short time
func move_spikes(target_y, time):
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(spikes, "position:y", target_y, time)

# someone walks onto the trap while the spikes are up
func _on_body_entered(body):
	if state == "up":
		hurt_body(body)

# hurts one body, but only once in each round
func hurt_body(body):
	if body in hurt:
		return
	hurt.append(body)
	var main = get_tree().current_scene
	if body.name == "ProtoController":
		# spike damage cannot be blocked with the shield
		main.damage_player(damage, false)
		main.show_message("Spikes!", 1.0)
	elif body.has_method("take_damage"):
		body.take_damage(1)
