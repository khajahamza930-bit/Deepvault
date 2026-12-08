extends Node3D

const DAMAGE = 1
const COOLDOWN = 0.5    # seconds between two swings
const REACH = 3.0       # how far the sword reaches

var cooldown = 0.0

func _process(delta):
	cooldown -= delta
	if Input.is_action_just_pressed("attack") and cooldown <= 0:
		attack()

func attack():
	cooldown = COOLDOWN

	# swing the weapon up and back down
	var tween = create_tween()
	tween.tween_property(self, "rotation_degrees:x", -60, 0.1)
	tween.tween_property(self, "rotation_degrees:x", 0, 0.2)

	# the weapon is inside the camera, so its parent is the camera
	var camera = get_parent()
	# the direction you are looking, flat on the floor
	var forward = -camera.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()

	# true if the sword hits at least one zombie
	var hit_something = false

	# check every zombie
	for zombie in get_tree().get_nodes_in_group("zombies"):
		var to_zombie = zombie.global_position - camera.global_position
		to_zombie.y = 0
		var distance = to_zombie.length()
		# too far away, skip this zombie
		if distance > REACH:
			continue
		# 1 = straight ahead, 0 = to the side, negative = behind you
		var in_front = forward.dot(to_zombie.normalized())
		if in_front > 0.6:
			zombie.take_damage(DAMAGE)
			hit_something = true

	# a small shake when the sword lands a hit
	if hit_something:
		get_tree().current_scene.shake(0.03, 0.1)
