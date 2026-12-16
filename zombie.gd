extends CharacterBody3D

const ZOMBIE_HURT_SOUND = preload("res://Audio/sfxmint-zombie-groan-01.wav")
const ZOMBIE_DEATH_SOUND = preload("res://Audio/dropLeather.ogg")
const BOSS_ROAR_SOUND = preload("res://Audio/sfxmint-monster-roar-01.wav")

# these settings can be changed for each zombie in the Inspector
@export var speed = 1.6
@export var health = 3
@export var bite_damage = 10
@export var see_distance = 8.0
@export var home_radius = 8.0
# turn this on for the boss, the boss gets its own health bar
@export var is_boss = false
@export var boss_name = "BOSS"

const BITE_DISTANCE = 1.2    # zombie can bite the player inside this distance
const BITE_TIME = 1.0        # seconds between two bites

const NORMAL_ATTACK_WINDUP = 0.40
const NORMAL_ATTACK_DURATION = 0.72
const NORMAL_ATTACK_LUNGE_DELAY = 0.42
const NORMAL_ATTACK_LUNGE_DURATION = 0.16
const NORMAL_ATTACK_LUNGE_DISTANCE = 0.15
const KNOCKBACK_POWER = 6.0  # how hard a hit pushes the zombie back
const PATH_TIME = 0.5        # how often the way to the player is updated
const STUN_TIME = 0.3        # seconds a zombie cannot move or bite after a hit

# Brute King second phase.
const BOSS_ENRAGE_HEALTH_RATIO = 0.5
const BOSS_ENRAGE_SPEED_MULTIPLIER = 1.3
const BOSS_ENRAGE_DAMAGE_MULTIPLIER = 1.35
const BOSS_ENRAGE_BITE_TIME_MULTIPLIER = 0.8

const BOSS_ARENA_MIN_X = -3.5
const BOSS_ARENA_MAX_X = 15.5
const BOSS_ARENA_MIN_Z = -15.5
const BOSS_ARENA_MAX_Z = -0.75
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var main = null
var player = null
var home_position = Vector3.ZERO
var agent = null
var bite_timer = 0.0
var path_timer = 0.0
var navigation_target = Vector3.ZERO
var navigation_target_position = Vector3.ZERO
var navigation_target_valid = false
var navigation_path_wait_frames = 0
var navigation_arrived = false
var patrol_target = Vector3.ZERO
var patrol_wait_timer = 0.0
var patrol_target_active = false
var stun_timer = 0.0
var normal_attack_active = false
var normal_attack_timer = 0.0
var normal_attack_hit_timer = 0.0
var normal_attack_hit_done = false
var normal_attack_direction = Vector3.ZERO
var normal_attack_lunge_timer = 0.0
var normal_attack_lunge_started = false
var knockback = Vector3.ZERO

var max_health = 3
var boss_bar_shown = false
var dead = false
var enraged = false

# all the mesh parts of the zombie, and the red material for the flash
var meshes = []
var flash_material = null

@onready var model = $Model

func _ready():
	# the player's sword looks for zombies in this group
	add_to_group("zombies")
	main = get_tree().current_scene
	home_position = global_position
	# remember the full health, for the boss bar
	max_health = health
	# find the player in the main scene
	player = main.get_node_or_null("ProtoController")
	if player == null:
		print("Player not found")
	# the agent finds a way around walls and pillars
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 0.6
	add_child(agent)

	# collect the mesh parts of the zombie model
	meshes = model.find_children("*", "MeshInstance3D", true, false)
	# a see-through red material that is shown on the zombie for a moment
	flash_material = StandardMaterial3D.new()
	flash_material.albedo_color = Color(1.0, 0.1, 0.1, 0.55)
	flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _physics_process(delta):
	# a dead zombie does nothing
	if dead:
		return

	# gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# count the timers down
	bite_timer -= delta
	stun_timer -= delta

	# a stunned zombie only slides back from the hit
	if stun_timer > 0:
		velocity.x = knockback.x
		velocity.z = knockback.z
		knockback = knockback.move_toward(Vector3.ZERO, 20.0 * delta)
		model.play_clip("idle")
		move_and_slide()
		_keep_normal_zombie_inside_home()
		_keep_boss_inside_arena()
		return


	if normal_attack_active:
		normal_attack_timer -= delta

		if player != null:
			var attack_to_player = player.global_position - global_position
			attack_to_player.y = 0
			if attack_to_player.length() > 0.01:
				rotation.y = atan2(attack_to_player.x, attack_to_player.z)

		# Begin the short lunge after the warning pause.
		if not normal_attack_lunge_started and normal_attack_timer <= NORMAL_ATTACK_DURATION - NORMAL_ATTACK_LUNGE_DELAY:
			normal_attack_lunge_started = true
			normal_attack_lunge_timer = NORMAL_ATTACK_LUNGE_DURATION

		if normal_attack_lunge_started and normal_attack_lunge_timer > 0.0:
			var lunge_speed = NORMAL_ATTACK_LUNGE_DISTANCE / NORMAL_ATTACK_LUNGE_DURATION
			velocity.x = normal_attack_direction.x * lunge_speed + knockback.x
			velocity.z = normal_attack_direction.z * lunge_speed + knockback.z
			normal_attack_lunge_timer -= delta
		else:
			velocity.x = knockback.x
			velocity.z = knockback.z

		if not normal_attack_hit_done:
			normal_attack_hit_timer -= delta
			if normal_attack_hit_timer <= 0.0:
				normal_attack_hit_done = true
				if player != null and main != null:
					var hit_offset = player.global_position - global_position
					hit_offset.y = 0
					if hit_offset.length() <= BITE_DISTANCE + 0.25:
						main.damage_player(bite_damage)
						main.trigger_zombie_jumpscare()

		knockback = knockback.move_toward(Vector3.ZERO, 20.0 * delta)

		if normal_attack_timer <= 0.0:
			normal_attack_active = false
			normal_attack_lunge_timer = 0.0
			normal_attack_lunge_started = false
			model.play_clip("idle")
		else:
			model.play_attack()

		move_and_slide()
		_keep_normal_zombie_inside_home()
		_keep_boss_inside_arena()
		return

	var direction = Vector3.ZERO
	if player != null:
		# direction and distance to the player, ignoring height
		var to_player = player.global_position - global_position
		to_player.y = 0
		var distance = to_player.length()

		# The boss activates only when the player enters his room.
		var player_inside_boss_room = is_boss and player.global_position.x >= BOSS_ARENA_MIN_X and player.global_position.x <= BOSS_ARENA_MAX_X and player.global_position.z >= BOSS_ARENA_MIN_Z and player.global_position.z <= BOSS_ARENA_MAX_Z

		if is_boss and player_inside_boss_room and not boss_bar_shown:
			boss_bar_shown = true
			main.show_boss_bar(boss_name, max_health, health)

		var player_offset_from_home = player.global_position - home_position
		player_offset_from_home.y = 0
		var player_inside_home_area = Vector2(player_offset_from_home.x, player_offset_from_home.z).length() <= home_radius

		var zombie_offset_from_home = global_position - home_position
		zombie_offset_from_home.y = 0
		var zombie_inside_home_area = Vector2(zombie_offset_from_home.x, zombie_offset_from_home.z).length() <= home_radius

		if is_boss:
			if player_inside_boss_room:
				if distance < BITE_DISTANCE:
					rotation.y = atan2(to_player.x, to_player.z)
					var attack_damage = bite_damage
					var attack_interval = BITE_TIME
					if enraged:
						attack_damage = int(round(bite_damage * BOSS_ENRAGE_DAMAGE_MULTIPLIER))
						attack_interval = BITE_TIME * BOSS_ENRAGE_BITE_TIME_MULTIPLIER
					if bite_timer <= 0:
						bite_timer = attack_interval
						main.damage_player(attack_damage)
				else:
					direction = get_chase_direction(to_player, delta)
			else:
				direction = Vector3.ZERO
		elif not player_inside_home_area or not zombie_inside_home_area:
			direction = get_navigation_direction(home_position, delta, true)
		elif distance < BITE_DISTANCE:
			rotation.y = atan2(to_player.x, to_player.z)
			if bite_timer <= 0:
				bite_timer = BITE_TIME
				normal_attack_active = true
				play_zombie_sound(ZOMBIE_HURT_SOUND, -7.0)
				normal_attack_timer = NORMAL_ATTACK_DURATION
				normal_attack_hit_timer = NORMAL_ATTACK_WINDUP
				normal_attack_hit_done = false
				normal_attack_direction = to_player.normalized()
				normal_attack_lunge_timer = 0.0
				normal_attack_lunge_started = false
		elif distance < see_distance:
			direction = get_chase_direction(to_player, delta)
		else:
			direction = get_patrol_direction(delta)

	if direction != Vector3.ZERO:
		var movement_speed = speed
		if is_boss and enraged:
			movement_speed *= BOSS_ENRAGE_SPEED_MULTIPLIER
		velocity.x = direction.x * movement_speed + knockback.x
		velocity.z = direction.z * movement_speed + knockback.z
		rotation.y = atan2(direction.x, direction.z)
		model.play_clip("run")
	else:
		velocity.x = knockback.x
		velocity.z = knockback.z
		if normal_attack_active:
			model.play_attack()
		else:
			model.play_clip("idle")

	knockback = knockback.move_toward(Vector3.ZERO, 20.0 * delta)
	move_and_slide()
	_keep_normal_zombie_inside_home()
	_keep_boss_inside_arena()

func _keep_boss_inside_arena():
	if not is_boss:
		return

	var clamped_position = global_position
	var hit_x_boundary = clamped_position.x < BOSS_ARENA_MIN_X or clamped_position.x > BOSS_ARENA_MAX_X
	var hit_z_boundary = clamped_position.z < BOSS_ARENA_MIN_Z or clamped_position.z > BOSS_ARENA_MAX_Z
	clamped_position.x = clampf(clamped_position.x, BOSS_ARENA_MIN_X, BOSS_ARENA_MAX_X)
	clamped_position.z = clampf(clamped_position.z, BOSS_ARENA_MIN_Z, BOSS_ARENA_MAX_Z)

	if hit_x_boundary:
		velocity.x = 0.0
		knockback.x = 0.0
	if hit_z_boundary:
		velocity.z = 0.0
		knockback.z = 0.0

	global_position = clamped_position
func _keep_normal_zombie_inside_home():
	if is_boss or home_radius <= 0.0:
		return
	var offset = global_position - home_position
	offset.y = 0.0
	var allowed_radius = maxf(0.0, home_radius - 0.15)
	if offset.length() > allowed_radius:
		var clamped_offset = offset.normalized() * allowed_radius
		global_position.x = home_position.x + clamped_offset.x
		global_position.z = home_position.z + clamped_offset.z
		velocity.x = 0.0
		velocity.z = 0.0
		knockback.x = 0.0
		knockback.z = 0.0

# works out which way to walk to reach the player
func get_chase_direction(to_player, delta):
	# The Brute King keeps his direct movement inside his arena.
	if is_boss:
		return to_player.normalized()

	return get_navigation_direction(player.global_position, delta, true)


func get_navigation_direction(target, delta, refresh_target = false):
	navigation_arrived = false

	if main == null or not main.nav_ready or agent == null:
		return Vector3.ZERO

	var nav_map = agent.get_navigation_map()

	if not nav_map.is_valid():
		return Vector3.ZERO

	if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
		return Vector3.ZERO

	path_timer -= delta





	if not navigation_target_valid or (refresh_target and path_timer <= 0.0 and navigation_target_position.distance_to(target) > 1.25):
		var closest_target = NavigationServer3D.map_get_closest_point(nav_map, target)

		if closest_target.distance_to(target) > 3.0:
			navigation_target_valid = false
			return Vector3.ZERO

		agent.target_position = closest_target
		navigation_target = closest_target
		navigation_target_position = target
		navigation_target_valid = true
		navigation_path_wait_frames = 0
		navigation_arrived = false
		path_timer = PATH_TIME
		return Vector3.ZERO

	# Give the navigation server time to calculate the new path.
	if navigation_path_wait_frames > 0:
		navigation_path_wait_frames -= 1
		return Vector3.ZERO

	# Update the navigation path once during this physics frame.
	var next_spot = agent.get_next_path_position()
	navigation_arrived = agent.is_navigation_finished()

	if navigation_arrived:
		return Vector3.ZERO

	var way = next_spot - global_position
	way.y = 0

	if way.length() < 0.05:
		return Vector3.ZERO

	return way.normalized()


func get_patrol_direction(delta):
	if is_boss or main == null or not main.nav_ready:
		return Vector3.ZERO

	if patrol_wait_timer > 0:
		patrol_wait_timer -= delta
		return Vector3.ZERO

	if not patrol_target_active:
		var angle = randf() * TAU
		var radius = sqrt(randf()) * home_radius * 0.55
		var target = home_position + Vector3(cos(angle) * radius, 0, sin(angle) * radius)

		var nav_map = agent.get_navigation_map()
		if not nav_map.is_valid():
			return Vector3.ZERO

		patrol_target = NavigationServer3D.map_get_closest_point(nav_map, target)

		if patrol_target.distance_to(target) > 3.0:
			return Vector3.ZERO

		patrol_target_active = true
		navigation_target_valid = false
		navigation_arrived = false

	var direction = get_navigation_direction(patrol_target, delta)

	if navigation_arrived:
		patrol_target_active = false
		patrol_wait_timer = randf_range(1.0, 2.5)
		navigation_target_valid = false
		navigation_path_wait_frames = 0
		return Vector3.ZERO

	return direction

func play_zombie_sound(sound: AudioStream, volume_db: float = 0.0):
	if main == null:
		return
	var audio = AudioStreamPlayer.new()
	audio.stream = sound
	audio.bus = "Master"
	audio.volume_db = volume_db
	main.add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

# the player's sword calls this
func take_damage(amount):
	# if the zombie is already dead, stop here
	if dead:
		return

	# A hit interrupts a normal zombie's attack.
	if not is_boss:
		normal_attack_active = false
		normal_attack_timer = 0.0
		normal_attack_hit_timer = 0.0
		normal_attack_lunge_timer = 0.0
		normal_attack_lunge_started = false
	health -= amount
	if health > 0:
		play_zombie_sound(ZOMBIE_HURT_SOUND)
	print("Zombie health: ", health)
	# Enter the second phase at half health.
	if is_boss and not enraged and health <= max_health * BOSS_ENRAGE_HEALTH_RATIO:
		enraged = true
		play_zombie_sound(BOSS_ROAR_SOUND)
		print("BRUTE KING ENRAGED!")
		main.show_message(boss_name + " IS ENRAGED!", 2.0)

	# the boss bar follows the boss health
	if is_boss:
		if not boss_bar_shown:
			boss_bar_shown = true
			main.show_boss_bar(boss_name, max_health, health)
		else:
			main.update_boss_bar(health)

	# the hit effect
	stun_timer = STUN_TIME
	flash_red()
	spawn_hit_particles()

	# push the zombie away from the player, the boss is pushed less
	if player != null:
		var push = global_position - player.global_position
		push.y = 0
		var power = KNOCKBACK_POWER
		if is_boss:
			power = KNOCKBACK_POWER * 0.3
		knockback = push.normalized() * power

	if health <= 0:
		die()

# shows the red material for a moment, then takes it away
func flash_red():
	for part in meshes:
		part.material_overlay = flash_material
	await get_tree().create_timer(0.12).timeout
	# the zombie may be gone by now
	if not is_instance_valid(self):
		return
	for part in meshes:
		part.material_overlay = null

# a small burst of red dots
func spawn_hit_particles():
	var particles = CPUParticles3D.new()
	particles.one_shot = true
	particles.amount = 12
	particles.lifetime = 0.5
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 60.0
	particles.initial_velocity_min = 2.0
	particles.initial_velocity_max = 4.0
	particles.gravity = Vector3(0, -9.8, 0)

	# each dot is a tiny red ball
	var ball = SphereMesh.new()
	ball.radius = 0.05
	ball.height = 0.1
	var ball_material = StandardMaterial3D.new()
	ball_material.albedo_color = Color(0.7, 0.0, 0.0)
	ball_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material = ball_material
	particles.mesh = ball

	# the particles live in the main scene, so they stay if the zombie dies
	main.add_child(particles)
	particles.global_position = global_position + Vector3(0, 1.2, 0)
	particles.emitting = true

	# remove the particles when they are finished
	await get_tree().create_timer(1.0).timeout
	particles.queue_free()

func die():
	dead = true
	play_zombie_sound(ZOMBIE_DEATH_SOUND)
	print("Zombie died")
	# the boss leaves a reward
	if is_boss:
		main.hide_boss_bar()
		main.show_message("The boss is dead!", 3.0)
		main.heal_player(50)
		if main != null and main.has_method("on_boss_defeated"):
			main.on_boss_defeated()
	# turn the collision off so the dead zombie does not block the way
	var body_shape = get_node_or_null("CollisionShape3D")
	if body_shape != null:
		body_shape.set_deferred("disabled", true)
	# stay on screen a moment, so you can see the last hit
	await get_tree().create_timer(0.25).timeout
	queue_free()
