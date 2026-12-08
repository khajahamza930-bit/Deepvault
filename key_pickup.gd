extends Area3D

func _ready():
	# build the area where the player can pick the key up
	var shape = CollisionShape3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 0.8
	shape.shape = sphere
	shape.position = Vector3(0, 0.5, 0)
	add_child(shape)

	# connect only if it is not connected already
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta):
	# spin the key slowly
	rotate_y(delta * 2)

func _on_body_entered(body):
	# only the player picks it up
	if body.name != "ProtoController":
		return
	get_tree().current_scene.give_key()
	print("Key picked up")
	queue_free()
