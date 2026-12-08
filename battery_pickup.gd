extends Area3D

# how much battery this pickup gives back
@export var charge = 40.0

func _ready():
	# build a small yellow box so the pickup can be seen
	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.18, 0.3, 0.18)
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.85, 0.1)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.8, 0.1)
	material.emission_energy_multiplier = 1.5
	box.material = material
	mesh.mesh = box
	mesh.position = Vector3(0, 0.3, 0)
	add_child(mesh)

	# build the pick-up area, but only if there is no collision shape yet
	var has_shape = false
	for child in get_children():
		if child is CollisionShape3D:
			has_shape = true
	if not has_shape:
		var shape = CollisionShape3D.new()
		var sphere = SphereShape3D.new()
		sphere.radius = 0.7
		shape.shape = sphere
		shape.position = Vector3(0, 0.3, 0)
		add_child(shape)

	# connect only if it is not connected already
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta):
	# spin the battery slowly
	rotate_y(delta * 2)

func _on_body_entered(body):
	# only the player picks it up
	if body.name != "ProtoController":
		return
	var main = get_tree().current_scene
	# if the battery is already full, leave it for later
	if main.battery >= 100:
		return
	main.add_battery(charge)
	print("Battery picked up")
	queue_free()
