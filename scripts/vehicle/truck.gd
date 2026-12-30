class_name PhaseOneTruck
extends VehicleBody3D

signal telemetry_changed(speed_kmh: float, rpm: float, gear_label: String)
signal trailer_status_changed(attached: bool)
signal impact_received(damage_percent: float)\nsignal air_pressure_changed(pressure_psi: float)\nsignal fuel_changed(fuel_litres: float)\nsignal differential_lock_changed(enabled: bool)

@export var idle_rpm: float = 650.0
@export var redline_rpm: float = 2400.0
@export var peak_torque_nm: float = 1850.0
@export var final_drive: float = 3.9
@export var gear_ratios: Array[float] = [-5.8, 0.0, 6.2, 4.1, 2.8, 1.95, 1.4, 1.0]
@export var max_steering_angle: float = 0.42
@export var steering_response: float = 2.2
@export var high_speed_steering_factor: float = 0.30
@export var service_brake_force: float = 42.0
@export var engine_brake_force: float = 900.0
@export var fuel_litres: float = 420.0
@export var fuel_use_per_second: float = 0.0025
@export var air_pressure_max_psi: float = 125.0
@export var air_pressure_recovery_psi_per_second: float = 5.5
@export var air_pressure_brake_drain: float = 12.0
@export var emergency_brake_threshold_psi: float = 42.0
@export var differential_lock_friction: float = 6.2
@export var damage_per_10000_impulse: float = 1.0
@export var automatic_transmission: bool = true
@export var camera_drag_sensitivity: float = 0.006
@export var camera_pitch_min: float = -0.18
@export var camera_pitch_max: float = 0.72

@onready var hitch_area: Area3D = $HitchArea
@onready var interior_camera: Camera3D = $CameraRig/InteriorCamera
@onready var exterior_camera: Camera3D = $CameraRig/ExteriorCamera
@onready var camera_rig: Node3D = $CameraRig

var current_gear: int = 1
var engine_rpm: float = 650.0
var trailer_attached: bool = false
var cargo_damage_percent: float = 0.0
var steering_mode: int = 0 # 0 arrows, 1 tilt, 2 touch wheel
var _steering_smoothed: float = 0.0
var _throttle: float = 0.0
var _brake: float = 0.0
var _camera_is_interior: bool = false
var _shift_lock: float = 0.0
var _camera_drag_active: bool = false\nvar air_pressure_psi: float = 125.0\nvar differential_lock_enabled: bool = false\nvar emergency_brake_active: bool = false\nvar _wheel_base_friction: Dictionary = {}

func _ready() -> void:
    mass = 12500.0
    center_of_mass = Vector3(0.0, -0.72, 0.12)
    contact_monitor = true
    max_contacts_reported = 16
    interior_camera.current = false
    exterior_camera.current = true
    hitch_area.area_entered.connect(_on_hitch_area_entered)\n    air_pressure_psi = air_pressure_max_psi\n    for wheel_node: Node in find_children("*", "VehicleWheel3D", true, false):\n        var wheel := wheel_node as VehicleWheel3D\n        _wheel_base_friction[wheel.get_instance_id()] = wheel.wheel_friction_slip

func _physics_process(delta: float) -> void:
    _throttle = Input.get_action_strength("throttle")
    _brake = Input.get_action_strength("brake")
    var steer_input: float = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
    if steering_mode == 1:
        var accel: Vector3 = Input.get_accelerometer()
        steer_input = clampf(accel.x * 0.75, -1.0, 1.0)
    _shift_lock = maxf(0.0, _shift_lock - delta)

    var speed_kmh: float = linear_velocity.length() * 3.6
    var speed_factor: float = clampf(speed_kmh / 100.0, 0.0, 1.0)
    var steer_limit: float = lerpf(1.0, high_speed_steering_factor, speed_factor)
    _steering_smoothed = move_toward(_steering_smoothed, steer_input * steer_limit, steering_response * delta)
    steering = _steering_smoothed * max_steering_angle

    if automatic_transmission and current_gear >= 2:
        _automatic_shift()
    engine_force = _calculate_engine_force(linear_velocity.length(), delta)
    if _brake > 0.55:\n        air_pressure_psi = maxf(0.0, air_pressure_psi - air_pressure_brake_drain * _brake * delta)\n    elif _throttle > 0.05 or engine_rpm > idle_rpm:\n        air_pressure_psi = minf(air_pressure_max_psi, air_pressure_psi + air_pressure_recovery_psi_per_second * delta)\n    emergency_brake_active = air_pressure_psi <= emergency_brake_threshold_psi\n    brake = _brake * service_brake_force\n    if emergency_brake_active:\n        brake = maxf(brake, service_brake_force * 1.35)\n    air_pressure_changed.emit(air_pressure_psi)
    if _throttle < 0.03 and linear_velocity.length() > 2.0 and current_gear >= 2:
        brake += engine_brake_force * clampf(linear_velocity.length() / 28.0, 0.0, 1.0)
    if fuel_litres <= 0.0:
        engine_force = 0.0
    else:
        var load_factor: float = clampf(engine_rpm / redline_rpm, 0.25, 1.25)\n        var fuel_rate: float = fuel_use_per_second * (0.12 + _throttle * 1.8) * load_factor\n        fuel_litres = maxf(0.0, fuel_litres - fuel_rate * delta)\n        fuel_changed.emit(fuel_litres)

    if Input.is_action_just_pressed("gear_up"):
        shift_gear(1)
    if Input.is_action_just_pressed("gear_down"):
        shift_gear(-1)
    if Input.is_action_just_pressed("toggle_camera"):
        toggle_camera()
    if Input.is_action_just_pressed("uncouple_trailer"):
        uncouple_trailer()
    if Input.is_action_just_pressed("toggle_transmission"):
        automatic_transmission = not automatic_transmission
    if Input.is_action_just_pressed("drive"):
        set_drive_selector("D")
    if Input.is_action_just_pressed("neutral"):
        set_drive_selector("N")
    if Input.is_action_just_pressed("reverse"):
        set_drive_selector("R")
    telemetry_changed.emit(speed_kmh, engine_rpm, get_gear_label())

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if touch.position.y <= get_viewport().get_visible_rect().size.y * 0.55:
            _camera_drag_active = touch.pressed and not _camera_is_interior
    elif event is InputEventScreenDrag and _camera_drag_active and not _camera_is_interior:
        var drag := event as InputEventScreenDrag
        camera_rig.rotate_y(-drag.relative.x * camera_drag_sensitivity)
        camera_rig.rotation.x = clampf(camera_rig.rotation.x - drag.relative.y * camera_drag_sensitivity, camera_pitch_min, camera_pitch_max)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
    for index: int in range(state.get_contact_count()):
        register_impact(state.get_contact_impulse(index).length())

func _calculate_engine_force(speed: float, delta: float) -> float:
    if current_gear == 1:
        engine_rpm = move_toward(engine_rpm, idle_rpm + _throttle * 260.0, delta * 700.0)
        return 0.0
    var ratio: float = gear_ratios[current_gear]
    var wheel_rpm: float = absf(speed) / (0.52 * TAU) * 60.0
    var target_rpm: float = clampf(maxf(idle_rpm, wheel_rpm * absf(ratio) * final_drive), idle_rpm, redline_rpm)
    if speed < 0.8:
        target_rpm = idle_rpm + _throttle * (redline_rpm - idle_rpm) * 0.24
    engine_rpm = move_toward(engine_rpm, target_rpm, delta * (650.0 + _throttle * 1100.0))
    var normalized_rpm: float = clampf(engine_rpm / redline_rpm, 0.0, 1.1)
    var torque_factor: float = smoothstep(0.12, 0.40, normalized_rpm) * (1.0 - 0.22 * smoothstep(0.78, 1.08, normalized_rpm))
    var torque: float = peak_torque_nm * torque_factor
    return torque * ratio * final_drive * 0.86 / 0.52 * _throttle

func _automatic_shift() -> void:
    if _shift_lock > 0.0:
        return
    if engine_rpm > redline_rpm * 0.88 and current_gear < gear_ratios.size() - 1:
        shift_gear(1)
    elif engine_rpm < idle_rpm + 300.0 and current_gear > 2 and _throttle > 0.25:
        shift_gear(-1)

func set_differential_lock(enabled: bool) -> void:\n    differential_lock_enabled = enabled\n    for wheel_node: Node in find_children("*", "VehicleWheel3D", true, false):\n        var wheel := wheel_node as VehicleWheel3D\n        if wheel.use_as_traction:\n            var base_friction: float = float(_wheel_base_friction.get(wheel.get_instance_id(), wheel.wheel_friction_slip))\n            wheel.wheel_friction_slip = differential_lock_friction if enabled else base_friction\n    differential_lock_changed.emit(enabled)\n\nfunc shift_gear(direction: int) -> void:
    if _shift_lock > 0.0:
        return
    var next_gear: int = clampi(current_gear + direction, 0, gear_ratios.size() - 1)
    if next_gear != current_gear:
        current_gear = next_gear
        _shift_lock = 0.35

func set_drive_selector(selector: String) -> void:
    match selector.to_upper():
        "R":
            current_gear = 0
        "N":
            current_gear = 1
        "D":
            current_gear = 2
    _shift_lock = 0.35

func get_gear_label() -> String:
    if current_gear == 0:
        return "R"
    if current_gear == 1:
        return "N"
    return ("AUTO D%d" % (current_gear - 1)) if automatic_transmission else ("MAN D%d" % (current_gear - 1))

func set_steering_mode(mode: int) -> void:
    steering_mode = clampi(mode, 0, 2)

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
    for node: Node in get_tree().get_nodes_in_group("active_trailer"):
        if node.has_method("detach_from_truck"):
            node.call("detach_from_truck")

func register_impact(impulse: float) -> void:
    if impulse > 1500.0:
        cargo_damage_percent = clampf(cargo_damage_percent + impulse / 10000.0 * damage_per_10000_impulse, 0.0, 100.0)
        impact_received.emit(cargo_damage_percent)

func _on_hitch_area_entered(area: Area3D) -> void:
    if area.is_in_group("trailer_kingpin"):
        var trailer: Node = area.get_parent()
        if trailer.has_method("attach_to_truck"):
            trailer.call("attach_to_truck", self)
