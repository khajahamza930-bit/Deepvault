extends Node3D

const DAMAGE = 1
const COOLDOWN = 0.5    # seconds between two swings

var cooldown = 0.0

# the ray is the sibling of this node, so we go up one level to find it
@onready var ray = $"../AttackRay"

func _process(delta):
	cooldown -= delta
	if Input.is_action_just_pressed("attack") and cooldown <= 0:
		attack()

func attack():
	print("Attack pressed")
	cooldown = COOLDOWN
	# swing the weapon up and back down
	var tween = create_tween()
	tween.tween_property(self, "rotation_degrees:x", -60, 0.1)
	tween.tween_property(self, "rotation_degrees:x", 0, 0.2)
	# check what the ray hits
	ray.force_raycast_update()
	print("Ray target: ", ray.target_position, " enabled: ", ray.enabled, " mask: ", ray.collision_mask)
	print("Ray is hitting something: ", ray.is_colliding())
	if ray.is_colliding():
		var target = ray.get_collider()
		print("Ray hit: ", target.name)
		if target.has_method("take_damage"):
			target.take_damage(DAMAGE)
