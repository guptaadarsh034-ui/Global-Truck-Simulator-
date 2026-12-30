class_name TruckCamera
extends Node3D
## Camera selector used by HeavyTruck. Keeps the active camera under this rig.

@export var camera_names: Array[StringName] = [&"ChaseCamera", &"InteriorCamera", &"ExteriorCamera"]
var _active_index: int = 0

func _ready() -> void:
    _activate_camera()

func toggle_camera() -> void:
    var cameras := _get_cameras()
    if cameras.is_empty():
        return
    _active_index = (_active_index + 1) % cameras.size()
    _activate_camera()

func _get_cameras() -> Array[Camera3D]:
    var cameras: Array[Camera3D] = []
    for camera_name: StringName in camera_names:
        var node := get_node_or_null(NodePath(String(camera_name)))
        if node is Camera3D:
            cameras.append(node as Camera3D)
    if cameras.is_empty():
        for node: Node in find_children("*", "Camera3D", true, false):
            cameras.append(node as Camera3D)
    return cameras

func _activate_camera() -> void:
    var cameras := _get_cameras()
    if cameras.is_empty():
        return
    _active_index = clampi(_active_index, 0, cameras.size() - 1)
    for index: int in range(cameras.size()):
        cameras[index].current = index == _active_index
