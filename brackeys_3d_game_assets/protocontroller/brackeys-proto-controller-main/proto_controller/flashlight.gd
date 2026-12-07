extends SpotLight3D

func _process(_delta):
	# the F key switches the flashlight on and off
	if Input.is_action_just_pressed("flashlight"):
		visible = not visible 
		
