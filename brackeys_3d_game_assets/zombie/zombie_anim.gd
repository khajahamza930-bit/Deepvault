extends Node3D

# drag zombie_idle.glb and zombie_run.glb into these slots
@export var idle_scene: PackedScene
@export var run_scene: PackedScene

var anim_player = null
var current_clip = ""

func _ready():
	# make an animation player and fill it with the two clips
	anim_player = AnimationPlayer.new()
	add_child(anim_player)
	var library = AnimationLibrary.new()
	add_clip(library, idle_scene, "idle")
	add_clip(library, run_scene, "run")
	anim_player.add_animation_library("", library)
	play_clip("idle")

# takes the first animation from another glb file
func add_clip(library, scene, clip_name):
	if scene == null:
		print("Missing file for ", clip_name)
		return
	var other = scene.instantiate()
	var other_player = other.find_child("AnimationPlayer", true, false)
	if other_player == null:
		print("No AnimationPlayer in file for ", clip_name)
	else:
		for n in other_player.get_animation_list():
			if n != "RESET":
				var anim = other_player.get_animation(n).duplicate()
				anim.loop_mode = Animation.LOOP_LINEAR
				# remove position tracks so the model stays on its body
				var i = anim.get_track_count() - 1
				while i >= 0:
					if anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
						anim.remove_track(i)
					i -= 1
				library.add_animation(clip_name, anim)
				break
	other.free()

# play a clip, but do nothing if it is already playing
func play_clip(clip_name):
	if clip_name == current_clip:
		return
	if anim_player.has_animation(clip_name):
		anim_player.play(clip_name)
		current_clip = clip_name
