class_name VisualRigBinder
extends Node

@export var physics_body_path: NodePath = NodePath("..")
@export var visual_root_path: NodePath = NodePath("../VisualRoot")
@export var steering_wheel_path: NodePath
@export var cabin_pivot_path: NodePath
@export var wheel_radius_override: float = 0.0
@export var steering_wheel_degrees_per_radian: float = 540.0
@export var cabin_pitch_limit_degrees: float = 4.0
@export var cabin_roll_limit_degrees: float = 5.0
@export var cabin_spring_strength: float = 34.0
@export var cabin_damping: float = 8.0\n@export var auto_apply_paint_shader: bool = true\n@export_range(0.0, 1.0, 0.01) var dirt_amount: float = 0.0

var _body: VehicleBody3D
var _visual_root: Node3D
var _steering_wheel: Node3D
var _cabin_pivot: Node3D
var _wheel_visuals: Dictionary = {}
var _cabin_pitch: float = 0.0
var _cabin_roll: float = 0.0
var _cabin_pitch_velocity: float = 0.0
var _cabin_roll_velocity: float = 0.0
var _base_visual_position: Vector3
var _base_visual_rotation: Vector3
var _base_cabin_rotation: Vector3

func _ready() -> void:
    _body = get_node_or_null(physics_body_path) as VehicleBody3D
    _visual_root = get_node_or_null(visual_root_path) as Node3D
    if _body == null or _visual_root == null:
        push_warning("VisualRigBinder needs a VehicleBody3D and a VisualRoot.")
        set_physics_process(false)
        return
    _base_visual_position = _visual_root.position
    _base_visual_rotation = _visual_root.rotation
    if not steering_wheel_path.is_empty():
        _steering_wheel = get_node_or_null(steering_wheel_path) as Node3D
    if not cabin_pivot_path.is_empty():
        _cabin_pivot = get_node_or_null(cabin_pivot_path) as Node3D
    if _cabin_pivot != null:
        _base_cabin_rotation = _cabin_pivot.rotation
    _bind_wheel_visuals()\n    if auto_apply_paint_shader:\n        _apply_paint_shader()

func _apply_paint_shader() -> void:\n    var paint_shader := load("res://shaders/mobile_truck_paint.gdshader") as Shader\n    if paint_shader == null:\n        return\n    var paint_material := ShaderMaterial.new()\n    paint_material.shader = paint_shader\n    paint_material.set_shader_parameter("dirt_amount", dirt_amount)\n    for mesh_node: Node in _visual_root.find_children("*", "MeshInstance3D", true, false):\n        var mesh_instance := mesh_node as MeshInstance3D\n        var node_name: String = mesh_instance.name.to_lower()\n        if node_name.contains("paint") or node_name.contains("body") or node_name.contains("chassis") or node_name.contains("cab"):\n            mesh_instance.material_override = paint_material\n\nfunc _bind_wheel_visuals() -> void:
    var wheel_nodes: Array[Node] = _body.find_children("*", "VehicleWheel3D", true, false)
    for wheel_node: Node in wheel_nodes:
        var wheel := wheel_node as VehicleWheel3D
        var visual_name: String = _visual_name_for_wheel(wheel.name)
        var visual := _visual_root.find_child(visual_name, true, false) as Node3D
        if visual != null:
            _wheel_visuals[wheel.get_instance_id()] = {"physics": wheel, "visual": visual, "base_rotation": visual.rotation, "spin_angle": 0.0}

func _visual_name_for_wheel(physics_name: String) -> String:
    var normalized: String = physics_name.to_lower()
    if normalized.contains("frontleft"):
        return "Wheel_FL"
    if normalized.contains("frontright"):
        return "Wheel_FR"
    if normalized.contains("rearleftfront"):
        return "Wheel_RL1"
    if normalized.contains("rearrightfront"):
        return "Wheel_RR1"
    if normalized.contains("rearleftrear"):
        return "Wheel_RL2"
    if normalized.contains("rearrightrear"):
        return "Wheel_RR2"
    if normalized.contains("axleleftfront"):
        return "Wheel_TL1"
    if normalized.contains("axlerightfront"):
        return "Wheel_TR1"
    if normalized.contains("axleleftrear"):
        return "Wheel_TL2"
    if normalized.contains("axlerightrear"):
        return "Wheel_TR2"
    return physics_name

func _physics_process(delta: float) -> void:
    if _body == null or _visual_root == null:
        return
    _animate_wheels()
    _animate_steering_wheel()
    _animate_cabin_suspension(delta)

func _animate_wheels() -> void:
    for entry_variant: Variant in _wheel_visuals.values():
        var entry: Dictionary = entry_variant
        var physics_wheel: VehicleWheel3D = entry["physics"] as VehicleWheel3D
        var visual_wheel: Node3D = entry["visual"] as Node3D
        if not is_instance_valid(physics_wheel) or not is_instance_valid(visual_wheel):
            continue
        var radius: float = wheel_radius_override if wheel_radius_override > 0.0 else physics_wheel.wheel_radius
        var spin: float = physics_wheel.get_rpm() * TAU / 60.0
        var base_rotation: Vector3 = entry["base_rotation"]
        visual_wheel.rotation = base_rotation + Vector3(spin * get_physics_process_delta_time(), 0.0, 0.0)
        if physics_wheel.use_as_steering:
            visual_wheel.rotation.y = base_rotation.y + physics_wheel.steering
        if radius <= 0.0:
            continue

func _animate_steering_wheel() -> void:
    if _steering_wheel == null:
        return
    var target_angle: float = 0.0
    for wheel_node: Node in _body.find_children("*", "VehicleWheel3D", true, false):
        var wheel := wheel_node as VehicleWheel3D
        if wheel.use_as_steering:
            target_angle = wheel.steering
            break
    _steering_wheel.rotation.z = -target_angle * deg_to_rad(steering_wheel_degrees_per_radian)

func _animate_cabin_suspension(delta: float) -> void:
    var local_velocity: Vector3 = _body.global_basis.inverse() * _body.linear_velocity
    var local_angular: Vector3 = _body.global_basis.inverse() * _body.angular_velocity
    var target_pitch: float = clampf(-local_velocity.z * 0.0025 - local_angular.x * 0.025, -deg_to_rad(cabin_pitch_limit_degrees), deg_to_rad(cabin_pitch_limit_degrees))
    var target_roll: float = clampf(local_velocity.x * 0.002 - local_angular.z * 0.025, -deg_to_rad(cabin_roll_limit_degrees), deg_to_rad(cabin_roll_limit_degrees))
    _cabin_pitch_velocity += (target_pitch - _cabin_pitch) * cabin_spring_strength * delta
    _cabin_roll_velocity += (target_roll - _cabin_roll) * cabin_spring_strength * delta
    _cabin_pitch_velocity *= exp(-cabin_damping * delta)
    _cabin_roll_velocity *= exp(-cabin_damping * delta)
    _cabin_pitch += _cabin_pitch_velocity * delta
    _cabin_roll += _cabin_roll_velocity * delta
    if _cabin_pivot != null:
        _cabin_pivot.rotation = _base_cabin_rotation + Vector3(_cabin_pitch, 0.0, _cabin_roll)
    else:
        _visual_root.rotation = _base_visual_rotation + Vector3(_cabin_pitch * 0.35, 0.0, _cabin_roll * 0.35)
        _visual_root.position = _base_visual_position + Vector3(0.0, absf(_cabin_pitch) * 0.08, 0.0)
