class_name AirBrakeSystem
extends Node

signal low_air_warning(pressure_psi: float)

@export var max_pressure_psi := 125.0
@export var cut_in_pressure_psi := 100.0
@export var cut_out_pressure_psi := 125.0
@export var compressor_rate_psi_per_second := 8.0
@export var leak_rate_psi_per_second := 0.08
@export var application_delay_seconds := 0.22
@export var release_delay_seconds := 0.35
@export var service_brake_max := 35.0
@export var parking_brake_force := 45.0

var reservoir_pressure_psi := 125.0
var compressor_running := false
var requested_service_brake := 0.0
var applied_service_brake := 0.0
var parking_brake_engaged := false
var _application_timer := 0.0
var _release_timer := 0.0
var _warned := false

func _physics_process(delta: float) -> void:
    reservoir_pressure_psi = maxf(0.0, reservoir_pressure_psi - leak_rate_psi_per_second * delta)
    if reservoir_pressure_psi <= cut_in_pressure_psi:
        compressor_running = true
    elif reservoir_pressure_psi >= cut_out_pressure_psi:
        compressor_running = false
    if compressor_running:
        reservoir_pressure_psi = minf(max_pressure_psi, reservoir_pressure_psi + compressor_rate_psi_per_second * delta)
    if requested_service_brake > applied_service_brake:
        _release_timer = 0.0
        _application_timer += delta
        if _application_timer >= application_delay_seconds:
            applied_service_brake = move_toward(applied_service_brake, requested_service_brake, delta * 3.8)
    else:
        _application_timer = 0.0
        _release_timer += delta
        if _release_timer >= release_delay_seconds:
            applied_service_brake = move_toward(applied_service_brake, requested_service_brake, delta * 2.8)
    if reservoir_pressure_psi < 65.0 and not _warned:
        _warned = true
        low_air_warning.emit(reservoir_pressure_psi)
    elif reservoir_pressure_psi > 75.0:
        _warned = false

func set_service_brake(amount: float) -> void:
    requested_service_brake = clampf(amount, 0.0, 1.0)

func get_brake_force() -> float:
    var pressure_factor := clampf(reservoir_pressure_psi / 100.0, 0.0, 1.0)
    return applied_service_brake * service_brake_max * pressure_factor + (parking_brake_force if parking_brake_engaged else 0.0)
