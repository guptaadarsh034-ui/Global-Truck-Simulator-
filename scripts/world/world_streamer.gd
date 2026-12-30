class_name WorldStreamer
extends Node3D

@export var player_path: NodePath
@export var chunk_scene: PackedScene
@export var chunk_size := 250.0
@export var load_radius := 650.0
@export var unload_radius := 850.0
@export var grid_width := 3
@export var grid_depth := 5

var _loaded: Dictionary = {}

func _process(_delta: float) -> void:
    var player := get_node_or_null(player_path) as Node3D
    if player == null or chunk_scene == null:
        return
    var center_x := int(round(player.global_position.x / chunk_size))
    var center_z := int(round(player.global_position.z / chunk_size))
    for x in range(center_x - grid_width, center_x + grid_width + 1):
        for z in range(center_z - grid_depth, center_z + grid_depth + 1):
            var key := Vector2i(x, z)
            var position := Vector3(x * chunk_size, 0.0, z * chunk_size)
            if position.distance_to(player.global_position) <= load_radius and not _loaded.has(key):
                var chunk := chunk_scene.instantiate() as Node3D
                add_child(chunk)
                chunk.global_position = position
                _loaded[key] = chunk
    var remove_keys: Array = []
    for key in _loaded:
        var chunk := _loaded[key] as Node3D
        if not is_instance_valid(chunk) or chunk.global_position.distance_to(player.global_position) > unload_radius:
            remove_keys.append(key)
    for key in remove_keys:
        if is_instance_valid(_loaded[key]):
            _loaded[key].queue_free()
        _loaded.erase(key)
