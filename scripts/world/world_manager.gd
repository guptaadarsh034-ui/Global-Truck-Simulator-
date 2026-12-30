class_name PhaseOneWorldManager
extends Node3D

signal depot_entered(depot_id: String, truck: PhaseOneTruck)

@export var truck_path: NodePath
@export_range(100.0, 500.0, 10.0) var chunk_size: float = 250.0
@export_range(1, 4, 1) var chunk_radius: int = 2
@export_range(16, 96, 1) var grid_resolution: int = 32
@export var noise_frequency: float = 0.0025
@export var terrain_amplitude: float = 10.0
@export var road_half_width: float = 7.0
@export var depot_spacing: float = 650.0

var _noise: FastNoiseLite = FastNoiseLite.new()
var _chunks: Dictionary = {}
var _pending_chunk_tasks: Dictionary = {}
var _wanted_chunks: Dictionary = {}
var _truck: PhaseOneTruck
var _arrow_root: Node3D
var _last_center: Vector2i = Vector2i(999999, 999999)

func _ready() -> void:
    _noise.seed = 81723
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    _noise.frequency = noise_frequency
    _truck = get_node_or_null(truck_path) as PhaseOneTruck
    if _truck == null:
        push_error("WorldManager requires a valid truck_path.")
        return
    _update_streaming(true)
    _create_depot("Depot A", Vector3(0.0, 0.25, -depot_spacing * 0.5))
    _create_depot("Depot B", Vector3(0.0, 0.25, depot_spacing * 0.5))
    _create_compass_arrow()

func _process(_delta: float) -> void:
    if not is_instance_valid(_truck):
        return
    var center := Vector2i(floori(_truck.global_position.x / chunk_size), floori(_truck.global_position.z / chunk_size))
    if center != _last_center:
        _update_streaming(false)

func refresh_streaming() -> void:
    _update_streaming(true)

func _update_streaming(force: bool) -> void:
    var center := Vector2i(floori(_truck.global_position.x / chunk_size), floori(_truck.global_position.z / chunk_size))
    if not force and center == _last_center:
        return
    _last_center = center
    var wanted: Dictionary = {}
    for x: int in range(center.x - chunk_radius, center.x + chunk_radius + 1):
        for z: int in range(center.y - chunk_radius, center.y + chunk_radius + 1):
            var key := Vector2i(x, z)
            wanted[key] = true
            if not _chunks.has(key):
                var chunk := _build_chunk(key)
                add_child(chunk)
                _chunks[key] = chunk
    for key_variant: Variant in _chunks.keys():
        var key: Vector2i = key_variant
        if not wanted.has(key):
            (_chunks[key] as Node3D).queue_free()
            _chunks.erase(key)

func _height_at(wx: float, wz: float) -> float:
    if absf(wx) <= road_half_width + 3.0:
        return 0.12
    var broad: float = _noise.get_noise_2d(wx, wz) * terrain_amplitude
    var detail: float = _noise.get_noise_2d(wx * 2.6 + 130.0, wz * 2.6 - 70.0) * terrain_amplitude * 0.16
    return broad + detail

func _queue_chunk_build(key: Vector2i) -> void:
    var result: Dictionary = {}
    var task_id: int = WorkerThreadPool.add_task(_generate_chunk_payload.bind(key, result), false, "Terrain chunk %d,%d" % [key.x, key.y])
    _pending_chunk_tasks[key] = {"task_id": task_id, "result": result}

func _generate_chunk_payload(key: Vector2i, result: Dictionary) -> void:
    var local_noise := FastNoiseLite.new()
    local_noise.seed = 81723
    local_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    local_noise.frequency = noise_frequency
    var origin_x: float = float(key.x) * chunk_size
    var origin_z: float = float(key.y) * chunk_size
    var side: int = grid_resolution + 1
    var step: float = chunk_size / float(grid_resolution)
    var heights := PackedFloat32Array()
    var vertices := PackedVector3Array()
    var colors := PackedColorArray()
    var normals := PackedVector3Array()
    var indices := PackedInt32Array()
    heights.resize(side * side)
    vertices.resize(side * side)
    colors.resize(side * side)
    normals.resize(side * side)
    for z: int in range(side):
        for x: int in range(side):
            var world_x: float = origin_x + float(x) * step
            var world_z: float = origin_z + float(z) * step
            var h: float = _sample_height(local_noise, world_x, world_z)
            var index: int = z * side + x
            heights[index] = h
            vertices[index] = Vector3(float(x) * step, h, float(z) * step)
            var shade: float = clampf((h + terrain_amplitude) / (terrain_amplitude * 2.0), 0.0, 1.0)
            colors[index] = Color(0.13 + shade * 0.08, 0.25 + shade * 0.12, 0.10 + shade * 0.04)
            var left_height: float = _sample_height(local_noise, world_x - step, world_z)
            var right_height: float = _sample_height(local_noise, world_x + step, world_z)
            var near_height: float = _sample_height(local_noise, world_x, world_z - step)
            var far_height: float = _sample_height(local_noise, world_x, world_z + step)
            normals[index] = Vector3(left_height - right_height, step * 2.0, near_height - far_height).normalized()
    for z: int in range(grid_resolution):
        for x: int in range(grid_resolution):
            var a: int = z * side + x
            var b: int = a + 1
            var cc: int = a + side + 1
            var d: int = a + side
            indices.append_array(PackedInt32Array([a, cc, b, a, d, cc]))
    result["origin_x"] = origin_x
    result["origin_z"] = origin_z
    result["side"] = side
    result["step"] = step
    result["heights"] = heights
    result["vertices"] = vertices
    result["colors"] = colors
    result["normals"] = normals
    result["indices"] = indices

func _sample_height(noise: FastNoiseLite, wx: float, wz: float) -> float:
    if absf(wx) <= road_half_width + 3.0:
        return 0.12
    var broad: float = noise.get_noise_2d(wx, wz) * terrain_amplitude
    var detail: float = noise.get_noise_2d(wx * 2.6 + 130.0, wz * 2.6 - 70.0) * terrain_amplitude * 0.16
    return broad + detail

func _collect_completed_chunks() -> void:
    for key_variant: Variant in _pending_chunk_tasks.keys():
        var key: Vector2i = key_variant
        var task: Dictionary = _pending_chunk_tasks[key]
        var task_id: int = int(task["task_id"])
        if not WorkerThreadPool.is_task_completed(task_id):
            continue
        WorkerThreadPool.wait_for_task_completion(task_id)
        _pending_chunk_tasks.erase(key)
        if not _wanted_chunks.has(key):
            continue
        var result: Dictionary = task["result"]
        var chunk := _build_chunk_from_payload(key, result)
        add_child(chunk)
        _chunks[key] = chunk

func _build_chunk(key: Vector2i) -> Node3D:
    var payload: Dictionary = {}
    _generate_chunk_payload(key, payload)
    return _build_chunk_from_payload(key, payload)

func _build_chunk_from_payload(key: Vector2i, payload: Dictionary) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "Chunk_%d_%d" % [key.x, key.y]
    var origin_x: float = float(payload["origin_x"])
    var origin_z: float = float(payload["origin_z"])
    var side: int = int(payload["side"])
    var step: float = float(payload["step"])
    chunk.position = Vector3(origin_x, 0.0, origin_z)
    var visual_root := Node3D.new()
    visual_root.name = "VisualRoot"
    chunk.add_child(visual_root)
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = payload["vertices"]
    arrays[Mesh.ARRAY_COLOR] = payload["colors"]
    arrays[Mesh.ARRAY_NORMAL] = payload["normals"]
    arrays[Mesh.ARRAY_INDEX] = payload["indices"]
    var terrain_mesh := ArrayMesh.new()
    terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var terrain_visual := MeshInstance3D.new()
    terrain_visual.mesh = terrain_mesh
    var terrain_material := StandardMaterial3D.new()
    terrain_material.vertex_color_use_as_albedo = true
    terrain_material.roughness = 1.0
    terrain_visual.material_override = terrain_material
    visual_root.add_child(terrain_visual)
    var terrain_body := StaticBody3D.new()
    terrain_body.name = "HeightfieldCollision"
    var terrain_collision := CollisionShape3D.new()
    var height_shape := HeightMapShape3D.new()
    height_shape.map_width = side
    height_shape.map_depth = side
    height_shape.map_min_height = -20.0
    height_shape.map_max_height = 20.0
    height_shape.map_data = payload["heights"]
    terrain_collision.shape = height_shape
    terrain_collision.position = Vector3(chunk_size * 0.5, 0.0, chunk_size * 0.5)
    terrain_collision.scale = Vector3(step, 1.0, step)
    terrain_body.add_child(terrain_collision)
    chunk.add_child(terrain_body)
    if key.x == 0:
        _add_highway_segment(chunk, visual_root)
    return chunk

func _add_roadside_multimeshes(visual_root: Node3D) -> void:
    var guardrail_mesh := BoxMesh.new()
    guardrail_mesh.size = Vector3(0.22, 0.72, chunk_size)
    var guardrails := MultiMesh.new()
    guardrails.transform_format = MultiMesh.TRANSFORM_3D
    guardrails.mesh = guardrail_mesh
    guardrails.instance_count = 2
    guardrails.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(-road_half_width - 1.1, 0.85, chunk_size * 0.5)))
    guardrails.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(road_half_width + 1.1, 0.85, chunk_size * 0.5)))
    var guardrail_instance := MultiMeshInstance3D.new()
    guardrail_instance.name = "BatchedGuardrails"
    guardrail_instance.multimesh = guardrails
    guardrail_instance.visibility_range_end = 230.0
    visual_root.add_child(guardrail_instance)

    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.18
    trunk_mesh.bottom_radius = 0.28
    trunk_mesh.height = 3.2
    var trunks := MultiMesh.new()
    trunks.transform_format = MultiMesh.TRANSFORM_3D
    trunks.mesh = trunk_mesh
    trunks.instance_count = 8
    var canopy_mesh := SphereMesh.new()
    canopy_mesh.radius = 1.8
    canopy_mesh.height = 3.2
    var canopies := MultiMesh.new()
    canopies.transform_format = MultiMesh.TRANSFORM_3D
    canopies.mesh = canopy_mesh
    canopies.instance_count = 8
    for index: int in range(8):
        var side: float = -1.0 if index % 2 == 0 else 1.0
        var route_z: float = float(index / 2) * 62.0 + 18.0
        var tree_position := Vector3(side * (road_half_width + 8.0), 1.6, route_z)
        trunks.set_instance_transform(index, Transform3D(Basis.IDENTITY, tree_position))
        canopies.set_instance_transform(index, Transform3D(Basis.IDENTITY, tree_position + Vector3(0.0, 2.1, 0.0)))
    var trunk_instance := MultiMeshInstance3D.new()
    trunk_instance.name = "BatchedTreeTrunks"
    trunk_instance.multimesh = trunks
    trunk_instance.visibility_range_end = 230.0
    visual_root.add_child(trunk_instance)
    var canopy_instance := MultiMeshInstance3D.new()
    canopy_instance.name = "BatchedTreeCanopies"
    canopy_instance.multimesh = canopies
    canopy_instance.visibility_range_end = 230.0
    visual_root.add_child(canopy_instance)

    var lamp_mesh := CylinderMesh.new()
    lamp_mesh.top_radius = 0.07
    lamp_mesh.bottom_radius = 0.11
    lamp_mesh.height = 5.0
    var lamps := MultiMesh.new()
    lamps.transform_format = MultiMesh.TRANSFORM_3D
    lamps.mesh = lamp_mesh
    lamps.instance_count = 4
    for index: int in range(4):
        var side: float = -1.0 if index % 2 == 0 else 1.0
        var lamp_z: float = float(index / 2) * 125.0 + 35.0
        lamps.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(side * (road_half_width + 4.5), 2.5, lamp_z)))
    var lamp_instance := MultiMeshInstance3D.new()
    lamp_instance.name = "BatchedStreetlamps"
    lamp_instance.multimesh = lamps
    lamp_instance.visibility_range_end = 230.0
    visual_root.add_child(lamp_instance)

func _add_highway_segment(chunk: Node3D, visual_root: Node3D) -> void:
    var road_mesh := BoxMesh.new()
    road_mesh.size = Vector3(road_half_width * 2.0, 0.24, chunk_size + 0.5)
    var road_visual := MeshInstance3D.new()
    road_visual.name = "HighwayRibbon"
    road_visual.mesh = road_mesh
    road_visual.position = Vector3(0.0, 0.20, chunk_size * 0.5)
    var road_material := StandardMaterial3D.new()
    road_material.albedo_color = Color(0.10, 0.11, 0.12)
    road_material.roughness = 0.95
    road_visual.material_override = road_material
    visual_root.add_child(road_visual)

    var road_body := StaticBody3D.new()
    var road_collision := CollisionShape3D.new()
    var road_shape := BoxShape3D.new()
    road_shape.size = road_mesh.size
    road_collision.shape = road_shape
    road_collision.position = road_visual.position
    road_body.add_child(road_collision)
    chunk.add_child(road_body)

func _create_depot(depot_id: String, depot_position: Vector3) -> void:
    var depot := Area3D.new()
    depot.name = depot_id.replace(" ", "")
    depot.position = depot_position
    var zone_collision := CollisionShape3D.new()
    var zone_shape := BoxShape3D.new()
    zone_shape.size = Vector3(26.0, 5.0, 34.0)
    zone_collision.shape = zone_shape
    depot.add_child(zone_collision)

    var visual_root := Node3D.new()
    visual_root.name = "VisualRoot"
    depot.add_child(visual_root)
    var pad := MeshInstance3D.new()
    var pad_mesh := BoxMesh.new()
    pad_mesh.size = Vector3(26.0, 0.25, 34.0)
    pad.mesh = pad_mesh
    pad.position.y = -0.05
    var pad_material := StandardMaterial3D.new()
    pad_material.albedo_color = Color(0.78, 0.55, 0.12) if depot_id == "Depot A" else Color(0.10, 0.55, 0.30)
    pad.material_override = pad_material
    visual_root.add_child(pad)
    add_child(depot)
    depot.body_entered.connect(_on_depot_body_entered.bind(depot_id))

func is_truck_in_depot(depot_id: String, truck: PhaseOneTruck) -> bool:
    var target_z: float = -depot_spacing * 0.5 if depot_id == "Depot A" else depot_spacing * 0.5
    return absf(truck.global_position.x) <= 13.0 and absf(truck.global_position.z - target_z) <= 17.0

func _on_depot_body_entered(body: Node3D, depot_id: String) -> void:
    if body is PhaseOneTruck:
        depot_entered.emit(depot_id, body as PhaseOneTruck)

func set_compass_target(depot_id: String) -> void:
    if not is_instance_valid(_arrow_root):
        return
    var target_z: float = -depot_spacing * 0.5 if depot_id == "Depot A" else depot_spacing * 0.5
    var direction := Vector3(0.0, 0.0, target_z) - _arrow_root.global_position
    direction.y = 0.0
    if direction.length_squared() > 0.01:
        _arrow_root.look_at(_arrow_root.global_position + direction, Vector3.UP)

func _create_compass_arrow() -> void:
    _arrow_root = Node3D.new()
    _arrow_root.name = "RouteCompass3D"
    _arrow_root.position = Vector3(0.0, 5.5, 0.0)
    _truck.add_child(_arrow_root)
    var arrow := MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = 0.0
    cone.bottom_radius = 0.7
    cone.height = 2.2
    arrow.mesh = cone
    arrow.rotation.x = -PI * 0.5
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(1.0, 0.72, 0.08)
    material.emission_enabled = true
    material.emission = Color(0.8, 0.35, 0.02)
    arrow.material_override = material
    var arrow_visual_root := Node3D.new()
    arrow_visual_root.name = "VisualRoot"
    _arrow_root.add_child(arrow_visual_root)
    arrow_visual_root.add_child(arrow)
    set_compass_target("Depot A")
