class_name PhaseOneWorldManager
extends Node3D

signal depot_entered(depot_id: String, truck: PhaseOneTruck)

@export var truck_path: NodePath
@export var chunk_size: float = 250.0
@export var chunk_radius: int = 2
@export var grid_resolution: int = 28
@export var noise_frequency: float = 0.0025
@export var terrain_amplitude: float = 12.0
@export var road_half_width: float = 7.0
@export var depot_spacing: float = 650.0

var _noise: FastNoiseLite = FastNoiseLite.new()
var _chunks: Dictionary = {}
var _depots: Dictionary = {}
var _truck: PhaseOneTruck
var _last_center: Vector2i = Vector2i(999999, 999999)

func _ready() -> void:
    _noise.seed = 81723
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    _noise.frequency = noise_frequency
    _truck = get_node_or_null(truck_path) as PhaseOneTruck
    if _truck == null:
        push_error("WorldManager: truck_path must point to the PhaseOneTruck node.")
        return
    _update_streaming(true)
    _create_depot("Depot A", Vector3(0.0, 1.0, -depot_spacing * 0.5))
    _create_depot("Depot B", Vector3(0.0, 1.0, depot_spacing * 0.5))

func _process(_delta: float) -> void:
    if not is_instance_valid(_truck):
        return
    var center: Vector2i = Vector2i(
        floori(_truck.global_position.x / chunk_size),
        floori(_truck.global_position.z / chunk_size)
    )
    if center != _last_center:
        _update_streaming(false)

func _update_streaming(force: bool) -> void:
    var center: Vector2i = Vector2i(
        floori(_truck.global_position.x / chunk_size),
        floori(_truck.global_position.z / chunk_size)
    )
    if not force and center == _last_center:
        return
    _last_center = center
    var wanted: Dictionary = {}
    for x: int in range(center.x - chunk_radius, center.x + chunk_radius + 1):
        for z: int in range(center.y - chunk_radius, center.y + chunk_radius + 1):
            var key: Vector2i = Vector2i(x, z)
            wanted[key] = true
            if not _chunks.has(key):
                var chunk: Node3D = _build_chunk(key)
                add_child(chunk)
                _chunks[key] = chunk
    var old_keys: Array = _chunks.keys()
    for key_variant: Variant in old_keys:
        var key: Vector2i = key_variant
        if not wanted.has(key):
            var old_chunk: Node3D = _chunks[key] as Node3D
            old_chunk.queue_free()
            _chunks.erase(key)

func _height_at(world_x: float, world_z: float) -> float:
    if absf(world_x) <= road_half_width + 2.0:
        return 0.15
    var broad: float = _noise.get_noise_2d(world_x, world_z)
    var detail: float = _noise.get_noise_2d(world_x * 2.7 + 200.0, world_z * 2.7 - 90.0)
    return broad * terrain_amplitude + detail * terrain_amplitude * 0.18

func _build_chunk(key: Vector2i) -> Node3D:
    var chunk: Node3D = Node3D.new()
    chunk.name = "Terrain_%d_%d" % [key.x, key.y]
    var origin_x: float = float(key.x) * chunk_size
    var origin_z: float = float(key.y) * chunk_size
    var terrain_mesh: ArrayMesh = _build_terrain_mesh(origin_x, origin_z)
    var terrain_instance: MeshInstance3D = MeshInstance3D.new()
    terrain_instance.name = "TerrainVisual"
    terrain_instance.mesh = terrain_mesh
    var terrain_material: StandardMaterial3D = StandardMaterial3D.new()
    terrain_material.albedo_color = Color(0.20, 0.34, 0.16)
    terrain_material.roughness = 1.0
    terrain_instance.material_override = terrain_material
    chunk.add_child(terrain_instance)
    var static_body: StaticBody3D = StaticBody3D.new()
    static_body.name = "TerrainCollision"
    var collision: CollisionShape3D = CollisionShape3D.new()
    var concave: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
    concave.set_faces(terrain_mesh.get_faces())
    collision.shape = concave
    static_body.add_child(collision)
    chunk.add_child(static_body)
    var road: MeshInstance3D = MeshInstance3D.new()
    road.name = "HighwayRibbon"
    var road_mesh: BoxMesh = BoxMesh.new()
    road_mesh.size = Vector3(road_half_width * 2.0, 0.25, chunk_size)
    road.mesh = road_mesh
    road.position = Vector3(origin_x + chunk_size * 0.5, 0.20, origin_z + chunk_size * 0.5)
    var road_material: StandardMaterial3D = StandardMaterial3D.new()
    road_material.albedo_color = Color(0.12, 0.12, 0.13)
    road.material_override = road_material
    chunk.add_child(road)
    var road_body: StaticBody3D = StaticBody3D.new()
    var road_collision: CollisionShape3D = CollisionShape3D.new()
    var road_shape: BoxShape3D = BoxShape3D.new()
    road_shape.size = road_mesh.size
    road_collision.shape = road_shape
    road_collision.position = road.position
    road_body.add_child(road_collision)
    chunk.add_child(road_body)
    return chunk

func _build_terrain_mesh(origin_x: float, origin_z: float) -> ArrayMesh:
    var tool: SurfaceTool = SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var step: float = chunk_size / float(grid_resolution)
    for z: int in range(grid_resolution):
        for x: int in range(grid_resolution):
            var x0: float = float(x) * step
            var x1: float = float(x + 1) * step
            var z0: float = float(z) * step
            var z1: float = float(z + 1) * step
            var a: Vector3 = Vector3(x0, _height_at(origin_x + x0, origin_z + z0), z0)
            var b: Vector3 = Vector3(x1, _height_at(origin_x + x1, origin_z + z0), z0)
            var c: Vector3 = Vector3(x1, _height_at(origin_x + x1, origin_z + z1), z1)
            var d: Vector3 = Vector3(x0, _height_at(origin_x + x0, origin_z + z1), z1)
            _add_triangle(tool, a, c, b)
            _add_triangle(tool, a, d, c)
    tool.generate_normals()
    return tool.commit()

func _add_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
    tool.set_normal(Vector3.UP)
    tool.add_vertex(a)
    tool.set_normal(Vector3.UP)
    tool.add_vertex(b)
    tool.set_normal(Vector3.UP)
    tool.add_vertex(c)

func _create_depot(depot_id: String, position: Vector3) -> void:
    var depot: Area3D = Area3D.new()
    depot.name = depot_id.replace(" ", "")
    depot.position = position
    depot.add_to_group("delivery_depot")
    depot.set_meta("depot_id", depot_id)
    var shape_node: CollisionShape3D = CollisionShape3D.new()
    var shape: BoxShape3D = BoxShape3D.new()
    shape.size = Vector3(24.0, 4.0, 30.0)
    shape_node.shape = shape
    depot.add_child(shape_node)
    var visual_root: Node3D = Node3D.new()
    visual_root.name = "VisualRoot"
    depot.add_child(visual_root)
    var pad: MeshInstance3D = MeshInstance3D.new()
    var pad_mesh: BoxMesh = BoxMesh.new()
    pad_mesh.size = Vector3(24.0, 0.3, 30.0)
    pad.mesh = pad_mesh
    pad.position.y = -1.2
    var pad_material: StandardMaterial3D = StandardMaterial3D.new()
    pad_material.albedo_color = Color(0.85, 0.62, 0.12) if depot_id == "Depot A" else Color(0.12, 0.65, 0.32)
    pad.material_override = pad_material
    visual_root.add_child(pad)
    add_child(depot)
    depot.body_entered.connect(_on_depot_body_entered.bind(depot_id))
    _depots[depot_id] = depot

func _on_depot_body_entered(body: Node3D, depot_id: String) -> void:
    if body is PhaseOneTruck:
        depot_entered.emit(depot_id, body as PhaseOneTruck)
