class_name PhaseOneTruck
extends VehicleBody3D

signal telemetry_changed(speed_kmh: float, rpm: float, gear_label: String)
signal trailer_status_changed(attached: bool)
signal impact_received(damage_percent: float)

@export_group("Engine")
@export var idle_rpm: float = 650.0
@export var redline_rpm: float = 2400.0
@export var peak_torque_nm: float = 1850.0
@export var final_drive: float = 3.90
@export var gear_ratios: Array[float] = [-5.80, 0.0, 6.20, 4.10, 2.80, 1.95, 1.40, 1.00]
@export var drivetrain_efficiency: float = 0.86
@export var engine_brake_force: float = 950.0

@export_group("Handling")
@export var max_steering_angle: float = 0.42
@export var steering_response: float = 2.2
@export var high_speed_steering_factor: float = 0.32
@export var service_brake_force: float = 38.0

@export_group("Fuel and damage")
@export var fuel_litres: float = 420.0
@export var fuel_use_per_second: float = 0.0025
@export var damage_per_10000_impulse: float = 1.0

@onready var visual_root: Node3D = $VisualRoot
@onready var hitch_area: Area3D = $HitchArea
@onready var interior_camera: Camera3D = $CameraRig/InteriorCamera
@onready var exterior_camera: Camera3D = $CameraRig/ExteriorCamera

var current_gear: int = 1
var engine_rpm: float = 650.0
var trailer_attached: bool = false
var cargo_damage_percent: float = 0.0
var _steering_input: float = 0.0
var _steering_smoothed: float = 0.0
var _throttle: float = 0.0
var _brake: float = 0.0
var _camera_is_interior: bool = false
var _shift_lock: float = 0.0

func _ready() -> void:
    mass = 12500.0
    center_of_mass = Vector3(0.0, -0.65, 0.12)
    contact_monitor = true
    max_contacts_reported = 8
    interior_camera.current = false
    exterior_camera.current = true
    hitch_area.area_entered.connect(_on_hitch_area_entered)

func _physics_process(delta: float) -> void:
    _read_input()
    _shift_lock = maxf(0.0, _shift_lock - delta)
    var speed_mps: float = linear_velocity.length()
    var speed_kmh: float = speed_mps * 3.6
    var steering_factor: float = lerpf(1.0, high_speed_steering_factor, clampf(speed_kmh / 105.0, 0.0, 1.0))
    _steering_smoothed = move_toward(_steering_smoothed, _steering_input * steering_factor, steering_response * delta)
    steering = _steering_smoothed * max_steering_angle
    engine_force = _calculate_engine_force(speed_mps, delta)
    brake = _brake * service_brake_force
    if _throttle < 0.03 and speed_mps > 2.0 and current_gear >= 2:
        brake += engine_brake_force * clampf(speed_mps / 25.0, 0.0, 1.0)
    if fuel_litres <= 0.0:
        engine_force = 0.0
    else:
        fuel_litres = maxf(0.0, fuel_litres - fuel_use_per_second * _throttle * delta)
    if Input.is_action_just_pressed("gear_up"):
        shift_gear(1)
    if Input.is_action_just_pressed("gear_down"):
        shift_gear(-1)
    if Input.is_action_just_pressed("toggle_camera"):
        toggle_camera()
    if Input.is_action_just_pressed("uncouple_trailer"):
        uncouple_trailer()
    telemetry_changed.emit(speed_kmh, engine_rpm, get_gear_label())

func _read_input() -> void:
    _throttle = Input.get_action_strength("throttle")
    _brake = Input.get_action_strength("brake")
    _steering_input = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")

func _calculate_engine_force(speed_mps: float, delta: float) -> float:
    if current_gear == 1:
        engine_rpm = move_toward(engine_rpm, idle_rpm + _throttle * 250.0, delta * 650.0)
        return 0.0
    var ratio: float = gear_ratios[current_gear]
    var wheel_rpm: float = absf(speed_mps) / (0.52 * TAU) * 60.0
    var coupled_rpm: float = wheel_rpm * absf(ratio) * final_drive
    var target_rpm: float = clampf(maxf(idle_rpm, coupled_rpm), idle_rpm, redline_rpm)
    if speed_mps < 0.8:
        target_rpm = idle_rpm + _throttle * (redline_rpm - idle_rpm) * 0.22
    engine_rpm = move_toward(engine_rpm, target_rpm, delta * (700.0 + _throttle * 1000.0))
    var normalized: float = clampf(engine_rpm / redline_rpm, 0.0, 1.1)
    var torque_rise: float = smoothstep(0.12, 0.42, normalized)
    var torque_fall: float = 1.0 - 0.24 * smoothstep(0.78, 1.08, normalized)
    var torque: float = peak_torque_nm * torque_rise * torque_fall
    return torque * ratio * final_drive * drivetrain_efficiency / 0.52 * _throttle

func shift_gear(direction: int) -> void:
    if _shift_lock > 0.0:
        return
    var next_gear: int = clampi(current_gear + direction, 0, gear_ratios.size() - 1)
    if next_gear != current_gear:
        current_gear = next_gear
        _shift_lock = 0.35

func get_gear_label() -> String:
    if current_gear == 0:
        return "R"
    if current_gear == 1:
        return "N"
    return str(current_gear - 1)

func toggle_camera() -> void:
    _camera_is_interior = not _camera_is_interior
    interior_camera.current = _camera_is_interior
    exterior_camera.current = not _camera_is_interior

func set_trailer_attached(attached: bool) -> void:
    trailer_attached = attached
    trailer_status_changed.emit(attached)

func uncouple_trailer() -> void:
    if not trailer_attached:
        return
    var trailers: Array[Node] = get_tree().get_nodes_in_group("active_trailer")
    for node: Node in trailers:
        if node.has_method("detach_from_truck"):
            node.call("detach_from_truck")
    set_trailer_attached(false)

func register_impact(impulse: float) -> void:
    if impulse <= 1500.0:
        return
    var added_damage: float = impulse / 10000.0 * damage_per_10000_impulse
    cargo_damage_percent = clampf(cargo_damage_percent + added_damage, 0.0, 100.0)
    impact_received.emit(cargo_damage_percent)

func _on_hitch_area_entered(area: Area3D) -> void:
    if area.is_in_group("trailer_kingpin") and area.get_parent().has_method("attach_to_truck"):
        area.get_parent().call("attach_to_truck", self)
