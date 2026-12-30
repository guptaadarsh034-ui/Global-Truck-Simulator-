class_name TruckLightingController
extends Node

@export var truck_path: NodePath = NodePath("..")
@export var low_left_path: NodePath = NodePath("../LowBeamLeft")
@export var low_right_path: NodePath = NodePath("../LowBeamRight")
@export var high_left_path: NodePath = NodePath("../HighBeamLeft")
@export var high_right_path: NodePath = NodePath("../HighBeamRight")
@export var brake_left_path: NodePath = NodePath("../BrakeLightLeft")
@export var brake_right_path: NodePath = NodePath("../BrakeLightRight")
@export var reverse_left_path: NodePath = NodePath("../ReverseLightLeft")
@export var reverse_right_path: NodePath = NodePath("../ReverseLightRight")
@export var indicator_left_path: NodePath = NodePath("../IndicatorLeft")
@export var indicator_right_path: NodePath = NodePath("../IndicatorRight")

var _truck: PhaseOneTruck
var _low_left: SpotLight3D
var _low_right: SpotLight3D
var _high_left: SpotLight3D
var _high_right: SpotLight3D
var _brake_left: OmniLight3D
var _brake_right: OmniLight3D
var _reverse_left: OmniLight3D
var _reverse_right: OmniLight3D
var _indicator_left: OmniLight3D
var _indicator_right: OmniLight3D
var _exhaust: GPUParticles3D\nvar _high_beam_enabled: bool = false
var _blink_clock: float = 0.0

func _ready() -> void:
    _truck = get_node_or_null(truck_path) as PhaseOneTruck
    _low_left = get_node_or_null(low_left_path) as SpotLight3D
    _low_right = get_node_or_null(low_right_path) as SpotLight3D
    _high_left = get_node_or_null(high_left_path) as SpotLight3D
    _high_right = get_node_or_null(high_right_path) as SpotLight3D
    _brake_left = get_node_or_null(brake_left_path) as OmniLight3D
    _brake_right = get_node_or_null(brake_right_path) as OmniLight3D
    _reverse_left = get_node_or_null(reverse_left_path) as OmniLight3D
    _reverse_right = get_node_or_null(reverse_right_path) as OmniLight3D
    _indicator_left = get_node_or_null(indicator_left_path) as OmniLight3D
    _indicator_right = get_node_or_null(indicator_right_path) as OmniLight3D
    _set_headlights(true)

func _process(delta: float) -> void:
    if _truck == null:
        return
    _blink_clock += delta\n    if _exhaust != null:\n        _exhaust.amount_ratio = clampf(0.25 + _truck._throttle * 0.75, 0.0, 1.0)
    if Input.is_action_just_pressed("toggle_high_beam"):
        _high_beam_enabled = not _high_beam_enabled
        _set_headlights(true)
    var braking: bool = _truck.brake > 0.1
    var reversing: bool = _truck.current_gear == 0
    if _brake_left != null:
        _brake_left.visible = braking
    if _brake_right != null:
        _brake_right.visible = braking
    if _reverse_left != null:
        _reverse_left.visible = reversing
    if _reverse_right != null:
        _reverse_right.visible = reversing
    var blink_on: bool = fposmod(_blink_clock, 1.0) < 0.5
    var left_on: bool = Input.is_action_pressed("signal_left") or Input.is_action_pressed("hazard_lights")
    var right_on: bool = Input.is_action_pressed("signal_right") or Input.is_action_pressed("hazard_lights")
    if _indicator_left != null:
        _indicator_left.visible = left_on and blink_on
    if _indicator_right != null:
        _indicator_right.visible = right_on and blink_on

func _set_headlights(low_enabled: bool) -> void:
    if _low_left != null:
        _low_left.visible = low_enabled
    if _low_right != null:
        _low_right.visible = low_enabled
    if _high_left != null:
        _high_left.visible = _high_beam_enabled
    if _high_right != null:
        _high_right.visible = _high_beam_enabled
