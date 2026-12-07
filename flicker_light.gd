extends OmniLight3D

var base_energy = 1.0
var timer = 0.0
var target = 1.0
var current = 1.0

func _ready():
	# remember the normal brightness of this light
	base_energy = light_energy
	# each torch starts at a different moment
	timer = randf() * 0.2

func _process(delta):
	timer -= delta
	if timer <= 0:
		# pick a new random brightness and a short time to wait
		target = randf_range(0.6, 1.2)
		timer = randf_range(0.05, 0.2)
	# move slowly toward the new brightness
	current = lerp(current, target, delta * 10.0)
	light_energy = base_energy * current
