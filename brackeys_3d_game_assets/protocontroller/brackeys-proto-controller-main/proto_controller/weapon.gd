extends Node3D

const COOLDOWN = 0.5    # seconds between two swings
const SWING_SOUND = preload("res://Audio/knifeSlice.ogg")
const HIT_SOUND = preload("res://Audio/knifeSlice2.ogg")

var cooldown = 0.0
var shown_level = 0

# the blade is a node called Blade inside the weapon
@onready var blade = get_node_or_null("Blade")

func _process(delta):
	cooldown -= delta

	# when the sword level changes, the blade gets a new colour
	var main = get_tree().current_scene
	if main.sword_level != shown_level:
		shown_level = main.sword_level
		update_blade_color()

	# no swinging while the shield is up
	if main.blocking:
		return

	if Input.is_action_just_pressed("attack") and cooldown <= 0:
		attack()

# level 1 is grey, level 2 is blue, level 3 is orange
func update_blade_color():
	if blade == null:
		return
	var material = StandardMaterial3D.new()
	if shown_level == 1:
		material.albedo_color = Color(0.7, 0.7, 0.75)
	elif shown_level == 2:
		material.albedo_color = Color(0.2, 0.5, 1.0)
		material.emission_enabled = true
		material.emission = Color(0.2, 0.5, 1.0)
	else:
		material.albedo_color = Color(1.0, 0.45, 0.1)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.4, 0.05)
	blade.material = material

func play_sound(sound: AudioStream):
		var audio = AudioStreamPlayer.new()
		audio.stream = sound
		audio.volume_db = -5.0
		add_child(audio)
		audio.finished.connect(audio.queue_free)
		audio.play()

func attack():
	cooldown = COOLDOWN
	play_sound(SWING_SOUND)

	# the damage and the reach come from the sword level in main.gd
	var main = get_tree().current_scene
	var damage = main.sword_damage
	var reach = main.sword_reach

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
		if distance > reach:
			continue
		# 1 = straight ahead, 0 = to the side, negative = behind you
		var in_front = forward.dot(to_zombie.normalized())
		if in_front > 0.6:
			zombie.take_damage(damage)
			hit_something = true

	# a small shake when the sword lands a hit
	if hit_something:
		play_sound(HIT_SOUND)
		main.shake(0.03, 0.1)
