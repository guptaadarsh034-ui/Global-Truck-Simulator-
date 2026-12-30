class_name HeavyTruck
extends VehicleBody3D

signal telemetry_updated(speed_kmh: float, rpm: float, gear: String, fuel: float)

@export var vehicle_mass_kg := 12500.0
@export var max_fuel_litres := 450.0
@export var fuel_consumption_l_per_hour := 24.0
@export var steering_limit_rad := 0.48
@export var steering_response := 2.8
@export var high_speed_steering_scale := 0.28
@export var engine_force_scale := 1.0
@export var brake_force_scale := 1.0

@onready var drivetrain: TruckDrivetrain = $Drivetrain
@onready var air_brakes: AirBrakeSystem = $AirBrakeSystem
@onready var camera_controller: TruckCamera = $CameraController

var fuel_litres := 450.0
var _steering_input := 0.0
var _steering_filtered := 0.0
var _throttle := 0.0
var _brake_input := 0.0

func _ready() -> void:
    mass = vehicle_mass_kg
    fuel_litres = minf(fuel_litres, max_fuel_litres)
    center_of_mass = Vector3(0.0, -0.65, 0.15)

func _physics_process(delta: float) -> void:
    _read_controls()
    var speed_mps := linear_velocity.length()
    var speed_ratio := clampf(speed_mps * 3.6 / 100.0, 0.0, 1.0)
    var steering_scale := lerpf(1.0, high_speed_steering_scale, speed_ratio)
    _steering_filtered = move_toward(_steering_filtered, _steering_input * steering_scale, steering_response * delta)
    steering = _steering_filtered * steering_limit_rad
    engine_force = drivetrain.get_wheel_force(speed_mps, _throttle, delta) * engine_force_scale
    air_brakes.set_service_brake(_brake_input)
    brake = air_brakes.get_brake_force() * brake_force_scale
    if Input.is_action_just_pressed("gear_up"):
        drivetrain.shift_up()
    if Input.is_action_just_pressed("gear_down"):
        drivetrain.shift_down()
    if Input.is_action_just_pressed("parking_brake"):
        air_brakes.parking_brake_engaged = not air_brakes.parking_brake_engaged
    if Input.is_action_just_pressed("toggle_camera"):
        camera_controller.toggle_camera()
    if _throttle > 0.05 and fuel_litres > 0.0:
        fuel_litres = maxf(0.0, fuel_litres - fuel_consumption_l_per_hour / 3600.0 * delta * (0.25 + _throttle))
    if fuel_litres <= 0.0:
        engine_force = 0.0
    telemetry_updated.emit(speed_mps * 3.6, drivetrain.engine_rpm, drivetrain.get_gear_text(), fuel_litres)

func _read_controls() -> void:
    _throttle = Input.get_action_strength("throttle")
    _brake_input = Input.get_action_strength("brake")
    _steering_input = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
