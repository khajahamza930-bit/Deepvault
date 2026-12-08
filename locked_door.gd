extends StaticBody3D

# the size of the door, change them in the Inspector if it does not fit
@export var width = 2.4
@export var height = 3.0

var opened = false
var body_shape = null
var door_mesh = null

func _ready():
	# the solid part of the door, it blocks the way
	body_shape = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(width, height, 0.3)
	body_shape.shape = box
	body_shape.position = Vector3(0, height / 2.0, 0)
	add_child(body_shape)

	# the picture of the door, a brown wooden box
	door_mesh = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(width, height, 0.3)
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.2, 0.1)
	material.roughness = 0.9
	box_mesh.material = material
	door_mesh.mesh = box_mesh
	door_mesh.position = Vector3(0, height / 2.0, 0)
	add_child(door_mesh)

	# an area in front of the door that notices the player
	var trigger = Area3D.new()
	var trigger_shape = CollisionShape3D.new()
	var trigger_box = BoxShape3D.new()
	trigger_box.size = Vector3(width + 1.0, height, 3.0)
	trigger_shape.shape = trigger_box
	trigger_shape.position = Vector3(0, height / 2.0, 0)
	trigger.add_child(trigger_shape)
	add_child(trigger)
	trigger.body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	# only the player can open the door
	if opened or body.name != "ProtoController":
		return
	var main = get_tree().current_scene
	if main.has_key:
		open_door()
	else:
		main.show_message("The door is locked. Find the key.", 2.5)

func open_door():
	opened = true
	get_tree().current_scene.show_message("The door unlocks.", 2.0)
	# the door stops blocking the way at once
	body_shape.set_deferred("disabled", true)
	# the door sinks into the floor, then it is removed
	var tween = create_tween()
	tween.tween_property(door_mesh, "position:y", -height / 2.0, 0.8)
	tween.tween_callback(queue_free)
