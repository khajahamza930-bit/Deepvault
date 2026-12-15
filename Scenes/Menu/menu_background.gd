extends Node3D

const WALL = preload("res://brackeys_3d_game_assets/dungeon_assets/building/wall.glb")
const FLOOR = preload("res://brackeys_3d_game_assets/dungeon_assets/building/floor_stone.glb")
const CHEST = preload("res://brackeys_3d_game_assets/dungeon_assets/props/chest_gold.glb")
const TORCH = preload("res://brackeys_3d_game_assets/dungeon_assets/props/torch_mounted.glb")
const PILLAR = preload("res://brackeys_3d_game_assets/dungeon_assets/building/pillar.glb")
const CEILING = preload("res://brackeys_3d_game_assets/dungeon_assets/building/ceiling.glb")

func _ready() -> void:
    create_environment()
    create_camera()
    create_floor()
    create_walls()
    create_ceiling()
    create_decorations()
    create_lights()

func create_environment() -> void:
    var world = WorldEnvironment.new()
    var environment = Environment.new()

    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.012, 0.014, 0.025)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.16, 0.18, 0.25)
    environment.ambient_light_energy = 0.35
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.glow_enabled = true
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.035, 0.035, 0.06)
    environment.fog_density = 0.025

    world.environment = environment
    add_child(world)

func create_camera() -> void:
    var camera = Camera3D.new()
    camera.name = "MenuCamera"
    camera.position = Vector3(0, 2.4, 13)
    camera.fov = 55.0
    camera.current = true
    add_child(camera)
    camera.look_at(Vector3(0, 1.3, -2), Vector3.UP)

func create_floor() -> void:
    for x in range(-2, 3):
        for z in range(-2, 3):
            var tile = FLOOR.instantiate()
            tile.position = Vector3(x * 4.0, 0, z * 4.0)
            add_child(tile)

func create_walls() -> void:
    for z in range(-2, 3):
        var left_wall = WALL.instantiate()
        left_wall.position = Vector3(-8, 0, z * 4.0)
        left_wall.rotation.y = PI / 2.0
        add_child(left_wall)

        var right_wall = WALL.instantiate()
        right_wall.position = Vector3(8, 0, z * 4.0)
        right_wall.rotation.y = PI / 2.0
        add_child(right_wall)

    var rear_wall = WALL.instantiate()
    rear_wall.position = Vector3(0, 0, -10)
    add_child(rear_wall)



func create_ceiling() -> void:
    for x in range(-2, 3):
        for z in range(-2, 3):
            var tile = CEILING.instantiate()
            tile.position = Vector3(x * 4.0, 4.0, z * 4.0)
            add_child(tile)

func create_decorations() -> void:
    var chest = CHEST.instantiate()
    chest.position = Vector3(0, 0, -5)
    add_child(chest)

    for z in [-5.0, 3.0]:
        var left_torch = TORCH.instantiate()
        left_torch.position = Vector3(-7.5, 2.0, z)
        left_torch.rotation.y = PI / 2.0
        add_child(left_torch)

        var right_torch = TORCH.instantiate()
        right_torch.position = Vector3(7.5, 2.0, z)
        right_torch.rotation.y = -PI / 2.0
        add_child(right_torch)

    for x in [-7.5, 7.5]:
        var pillar = PILLAR.instantiate()
        pillar.position = Vector3(x, 0, -9)
        add_child(pillar)

func create_lights() -> void:
    for x in [-6.5, 6.5]:
        for z in [-5.0, 3.0]:
            var light = OmniLight3D.new()
            light.position = Vector3(x, 2.7, z)
            light.light_color = Color(1.0, 0.69, 0.38)
            light.light_energy = 2.0
            light.omni_range = 9.0
            add_child(light)
