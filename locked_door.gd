extends StaticBody3D

@export var width: float = 2.4
@export var height: float = 3.0

var opened: bool = false
var player_nearby: bool = false

var body_shape: CollisionShape3D
var door_mesh: MeshInstance3D
var prompt_label: Label3D

func _ready() -> void:
	# Create the solid door collision.
	body_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 0.3)
	body_shape.shape = box
	body_shape.position = Vector3(0, height / 2.0, 0)
	add_child(body_shape)

	# Create the wooden door mesh.
	door_mesh = MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(width, height, 0.3)

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.2, 0.1)
	material.roughness = 0.9
	box_mesh.material = material

	door_mesh.mesh = box_mesh
	door_mesh.position = Vector3(0, height / 2.0, 0)
	add_child(door_mesh)

	# Display an interaction prompt above the door.
	prompt_label = Label3D.new()
	prompt_label.position = Vector3(0, height + 0.45, 0)
	prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt_label.font_size = 48
	prompt_label.pixel_size = 0.005
	prompt_label.modulate = Color(1.0, 0.85, 0.45, 1.0)
	prompt_label.visible = false
	add_child(prompt_label)

	# Detect when the player enters or leaves the interaction area.
	var trigger := Area3D.new()
	var trigger_shape := CollisionShape3D.new()
	var trigger_box := BoxShape3D.new()

	trigger_box.size = Vector3(width + 1.0, height, 3.0)
	trigger_shape.shape = trigger_box
	trigger_shape.position = Vector3(0, height / 2.0, 0)

	trigger.add_child(trigger_shape)
	add_child(trigger)

	trigger.body_entered.connect(_on_body_entered)
	trigger.body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	if not player_nearby or opened:
		return

	var main = get_tree().current_scene
	if main == null:
		return

	if main.has_key:
		prompt_label.text = "E - UNLOCK"
	else:
		prompt_label.text = "LOCKED - FIND KEY"

	if Input.is_action_just_pressed("interact"):
		if main.has_key:
			open_door()
		else:
			main.show_message("The door is locked. Find the key.", 2.5)


func _on_body_entered(body: Node3D) -> void:
	if opened or body.name != "ProtoController":
		return

	player_nearby = true
	prompt_label.visible = true


func _on_body_exited(body: Node3D) -> void:
	if body.name != "ProtoController":
		return

	player_nearby = false
	prompt_label.visible = false


func open_door() -> void:
	if opened:
		return

	var main = get_tree().current_scene
	if main == null or not main.has_key:
		return

	opened = true

	# Consume the key and update the existing HUD.
	main.has_key = false

	if main.key_label != null:
		main.key_label.text = "Key: none"

	main.show_message("The door unlocks!", 2.0)

	prompt_label.visible = false
	body_shape.set_deferred("disabled", true)

	# Animate the door down and remove it.
	var tween := create_tween()
	tween.tween_property(door_mesh, "position:y", -height / 2.0, 0.8)
	tween.tween_callback(queue_free)
