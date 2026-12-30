class_name MobileDayNightController
extends Node

@export var world_environment_path: NodePath = NodePath("../WorldEnvironment")
@export var sun_path: NodePath = NodePath("../DirectionalLight3D")
@export_range(60.0, 3600.0, 1.0) var full_day_seconds: float = 900.0
@export_range(0.0, 24.0, 0.1) var starting_hour: float = 8.0
@export var fog_density_day: float = 0.0015
@export var fog_density_night: float = 0.0025

var _world_environment: WorldEnvironment
var _sun: DirectionalLight3D
var _environment: Environment
var _sky_material: PhysicalSkyMaterial
var time_of_day_hours: float = 8.0

func _ready() -> void:
    _world_environment = get_node_or_null(world_environment_path) as WorldEnvironment
    _sun = get_node_or_null(sun_path) as DirectionalLight3D
    if _world_environment == null or _sun == null:
        push_warning("DayNightController needs WorldEnvironment and DirectionalLight3D paths.")
        set_process(false)
        return
    _environment = _world_environment.environment
    if _environment == null:
        _environment = Environment.new()
        _world_environment.environment = _environment
    var sky := Sky.new()
    _sky_material = PhysicalSkyMaterial.new()
    sky.sky_material = _sky_material
    _environment.background_mode = Environment.BG_SKY
    _environment.sky = sky
    _environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    _environment.tonemap_mode = Environment.TONE_MAPPER_ACES
    _environment.fog_enabled = true
    _environment.fog_light_color = Color(0.63, 0.72, 0.82)
    _environment.fog_density = fog_density_day
    _environment.fog_sky_affect = 0.25
    _sun.shadow_enabled = true
    _sun.directional_shadow_max_distance = 120.0
    _sun.directional_shadow_split_1 = 0.12
    _sun.directional_shadow_split_2 = 0.32
    _sun.directional_shadow_split_3 = 0.62
    time_of_day_hours = starting_hour
    _update_sun_and_sky()

func _process(delta: float) -> void:
    time_of_day_hours = fposmod(time_of_day_hours + (24.0 / full_day_seconds) * delta, 24.0)
    _update_sun_and_sky()

func _update_sun_and_sky() -> void:
    var solar_angle: float = (time_of_day_hours / 24.0) * TAU - PI * 0.5
    _sun.rotation = Vector3(solar_angle, deg_to_rad(-25.0), 0.0)
    var daylight: float = clampf(sin(solar_angle) * 1.7 + 0.25, 0.02, 1.0)
    _sun.light_energy = daylight * 1.25
    _sun.light_color = Color(1.0, 0.78, 0.58).lerp(Color(1.0, 0.97, 0.88), daylight)
    _environment.fog_density = lerpf(fog_density_night, fog_density_day, daylight)
    _environment.ambient_light_energy = lerpf(0.18, 0.75, daylight)
    if _sky_material != null:
        _sky_material.energy_multiplier = lerpf(0.25, 1.0, daylight)
