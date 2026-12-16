extends Node3D

# Animation scenes used by the zombie model.
@export var idle_scene: PackedScene
@export var run_scene: PackedScene
@export var attack_scene: PackedScene

var anim_player = null
var current_clip = ""

func _ready():
    anim_player = AnimationPlayer.new()
    add_child(anim_player)
    anim_player.animation_finished.connect(_on_attack_animation_finished)

    var library = AnimationLibrary.new()

    add_clip(library, idle_scene, "idle", true)
    add_clip(library, run_scene, "run", true)
    add_clip(library, attack_scene, "attack", false)

    anim_player.add_animation_library("", library)
    play_clip("idle")


# Loads the first animation from another GLB file.
func add_clip(library, scene, clip_name, should_loop = true):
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

                if should_loop:
                    anim.loop_mode = Animation.LOOP_LINEAR
                else:
                    anim.loop_mode = Animation.LOOP_NONE

                # Remove position tracks so the model stays in place.
                var i = anim.get_track_count() - 1
                while i >= 0:
                    if anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
                        anim.remove_track(i)
                    i -= 1

                library.add_animation(clip_name, anim)
                break

    other.free()


# Plays a clip only when it is not already playing.
func play_clip(clip_name):
    if clip_name == current_clip:
        return

    if anim_player.has_animation(clip_name):
        anim_player.play(clip_name)
        current_clip = clip_name


# Plays the one-shot attack lunge.
func play_attack():
    if anim_player == null or not anim_player.has_animation("attack"):
        play_clip("idle")
        return

    # Do not restart the one-shot while the same attack is still active.
    if current_clip == "attack_finished":
        return

    if current_clip != "attack":
        anim_player.play("attack")
        current_clip = "attack"


func _on_attack_animation_finished(animation_name):
    if animation_name == "attack" and current_clip == "attack":
        # Keep a marker until zombie.gd exits its attack state.
        current_clip = "attack_finished"
        if anim_player.has_animation("idle"):
            anim_player.play("idle")
