class_name TruckDrivetrain
extends Node

signal gear_changed(gear: int)

@export_group("Engine")
@export var idle_rpm := 600.0
@export var redline_rpm := 2300.0
@export var max_torque_nm := 1850.0
@export var engine_brake_torque_nm := 180.0

@export_group("Transmission")
@export var gear_ratios: Array[float] = [-5.8, 0.0, 6.7, 4.2, 2.8, 1.9, 1.35, 1.0, 0.78]
@export var final_drive_ratio := 3.9
@export_range(0.5, 1.0) var drivetrain_efficiency := 0.88
@export var automatic := true
@export var upshift_rpm := 2050.0
@export var downshift_rpm := 950.0
@export var shift_time := 0.45
@export var wheel_radius_m := 0.52

var gear := 1 # 0 reverse, 1 neutral, 2+ forward
var engine_rpm := 600.0
var engine_running := true
var shift_timer := 0.0
var clutch_engagement := 1.0

func _physics_process(delta: float) -> void:
    if shift_timer > 0.0:
        shift_timer = maxf(0.0, shift_timer - delta)
        clutch_engagement = 0.0 if shift_timer > shift_time * 0.25 else 0.5
    else:
        clutch_engagement = move_toward(clutch_engagement, 1.0, delta * 3.0)

func torque_at_rpm(rpm: float) -> float:
    var x := clampf(rpm / redline_rpm, 0.0, 1.15)
    var rise := smoothstep(0.18, 0.48, x)
    var fall := 1.0 - 0.22 * smoothstep(0.78, 1.08, x)
    return max_torque_nm * rise * fall

func update_from_vehicle_speed(speed_mps: float, throttle: float, delta: float) -> float:
    if not engine_running:
        engine_rpm = 0.0
        return 0.0
    if automatic and shift_timer <= 0.0 and gear >= 2:
        if engine_rpm > upshift_rpm and gear < gear_ratios.size() - 1:
            shift_to(gear + 1)
        elif engine_rpm < downshift_rpm and gear > 2 and throttle > 0.35:
            shift_to(gear - 1)
    var ratio := gear_ratios[gear] if gear >= 0 and gear < gear_ratios.size() else 0.0
    var wheel_rpm := absf(speed_mps) / maxf(wheel_radius_m, 0.05) * 60.0 / TAU
    var coupled_rpm := wheel_rpm * absf(ratio) * final_drive_ratio
    var target_rpm := idle_rpm + throttle * (redline_rpm - idle_rpm) * 0.12
    if absf(ratio) > 0.01 and absf(speed_mps) > 0.5 and shift_timer <= 0.0:
        target_rpm = maxf(idle_rpm, coupled_rpm)
    target_rpm = clampf(target_rpm, idle_rpm, redline_rpm * 1.08)
    engine_rpm = move_toward(engine_rpm, target_rpm, delta * (850.0 + throttle * 1100.0))
    return torque_at_rpm(engine_rpm) * ratio * final_drive_ratio * drivetrain_efficiency * clutch_engagement

func get_wheel_force(speed_mps: float, throttle: float, delta: float) -> float:
    var ratio := gear_ratios[gear] if gear >= 0 and gear < gear_ratios.size() else 0.0
    if absf(ratio) < 0.001:
        update_from_vehicle_speed(speed_mps, throttle, delta)
        return 0.0
    return update_from_vehicle_speed(speed_mps, throttle, delta) / maxf(wheel_radius_m, 0.05) * clampf(throttle, 0.0, 1.0)

func shift_up() -> void:
    if gear < gear_ratios.size() - 1:
        shift_to(gear + 1)

func shift_down() -> void:
    if gear > 0:
        shift_to(gear - 1)

func shift_to(new_gear: int) -> void:
    if new_gear < 0 or new_gear >= gear_ratios.size() or new_gear == gear:
        return
    gear = new_gear
    shift_timer = shift_time
    gear_changed.emit(gear)

func get_gear_text() -> String:
    return "R" if gear == 0 else ("N" if gear == 1 else str(gear - 1))
