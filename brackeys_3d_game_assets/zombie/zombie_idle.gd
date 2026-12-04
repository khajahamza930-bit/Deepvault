extends Node3D

func _ready():
	# look for the animation player inside the zombie model
	var anim_player = find_child("AnimationPlayer", true, false)
	if anim_player == null:
		print("No AnimationPlayer found in the zombie")
		return

	# show the names of the animations in the Output panel
	var names = anim_player.get_animation_list()
	print("Zombie animations: ", names)

	# play the first animation and make it loop
	var first_name = names[0]
	anim_player.get_animation(first_name).loop_mode = Animation.LOOP_LINEAR
	anim_player.play(first_name)
