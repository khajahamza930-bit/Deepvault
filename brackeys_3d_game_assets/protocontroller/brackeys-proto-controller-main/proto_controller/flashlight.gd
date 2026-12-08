extends SpotLight3D

const DRAIN_PER_SECOND = 1.5   # battery lost per second while the light is on

var base_energy = 3.0

func _ready():
	# remember the normal brightness
	base_energy = light_energy

func _process(delta):
	var main = get_tree().current_scene

	# the F key switches the flashlight on and off
	if Input.is_action_just_pressed("flashlight"):
		if visible:
			visible = false
		elif main.battery > 0:
			visible = true

	# nothing more to do while the light is off
	if not visible:
		return

	# the light uses up the battery
	main.drain_battery(DRAIN_PER_SECOND * delta)
	if main.battery <= 0:
		visible = false
		return

	# when the battery is low, the light flickers and gets dim
	if main.battery < 20:
		light_energy = base_energy * randf_range(0.2, 0.8)
	else:
		light_energy = base_energy
