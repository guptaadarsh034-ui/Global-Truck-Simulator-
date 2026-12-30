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
    _create_depot("Depot A", Vector3(0.0, 1.0, -depot_spacing * 0.5))
    _create_depot("Depot B", Vector3(0.0, 1.0, depot_spacing * 0.5))
    _create_compass_arrow()

func _process(_delta: float) -> void:
    if is_instance_valid(_truck):
        var center: Vector2i = Vector2i(floori(_truck.global_position.x / chunk_size), floori(_truck.global_position.z / chunk_size))
        if center != _last_center:
            _update_streaming(false)

func _update_streaming(force: bool) -> void:
    var center: Vector2i = Vector2i(floori(_truck.global_position.x / chunk_size), floori(_truck.global_position.z / chunk_size))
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
    for key_variant: Variant in _chunks.keys():
        var key: Vector2i = key_variant
        if not wanted.has(key):
            (_chunks[key] as Node3D).queue_free()
            _chunks.erase(key)

func _height_at(wx: float, wz: float) -> float:
    if absf(wx) <= road_half_width + 2.0:
        return 0.15
    return _noise.get_noise_2d(wx, wz) * terrain_amplitude + _noise.get_noise_2d(wx * 2.7 + 200.0, wz * 2.7 - 90.0) * terrain_amplitude * 0.18

func _build_chunk(key: Vector2i) -> Node3D:
    var chunk: Node3D = Node3D.new()
    chunk.name = "Terrain_%d_%d" % [key.x, key.y]
    var ox: float = float(key.x) * chunk_size
    var oz: float = float(key.y) * chunk_size
    chunk.position = Vector3(ox, 0.0, oz)
    var visual_root: Node3D = Node3D.new()
    visual_root.name = "VisualRoot"
    chunk.add_child(visual_root)
    var tool: SurfaceTool = SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var step: float = chunk_size / float(grid_resolution)
    for z: int in range(grid_resolution):
        for x: int in range(grid_resolution):
            var x0: float = x * step
            var x1: float = (x + 1) * step
            var z0: float = z * step
            var z1: float = (z + 1) * step
            var a: Vector3 = Vector3(x0, _height_at(ox + x0, oz + z0), z0)
            var b: Vector3 = Vector3(x1, _height_at(ox + x1, oz + z0), z0)
            var c: Vector3 = Vector3(x1, _height_at(ox + x1, oz + z1), z1)
            var d: Vector3 = Vector3(x0, _height_at(ox + x0, oz + z1), z1)
            tool.add_vertex(a)
            tool.add_vertex(c)
            tool.add_vertex(b)
            tool.add_vertex(a)
            tool.add_vertex(d)
            tool.add_vertex(c)
    tool.generate_normals()
    var terrain_mesh: ArrayMesh = tool.commit()
    var terrain_visual: MeshInstance3D = MeshInstance3D.new()
    terrain_visual.mesh = terrain_mesh
    var ground_material: StandardMaterial3D = StandardMaterial3D.new()
    ground_material.albedo_color = Color(0.20, 0.34, 0.16)
    terrain_visual.material_override = ground_material
    visual_root.add_child(terrain_visual)
    var terrain_body: StaticBody3D = StaticBody3D.new()
    var terrain_collision: CollisionShape3D = CollisionShape3D.new()
    var concave: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
    concave.set_faces(terrain_mesh.get_faces())
    terrain_collision.shape = concave
    terrain_body.add_child(terrain_collision)
    chunk.add_child(terrain_body)
    if key.x == 0:
        var road: MeshInstance3D = MeshInstance3D.new()
        road.name = "HighwayRibbon"
        var road_mesh: BoxMesh = BoxMesh.new()
        road_mesh.size = Vector3(road_half_width * 2.0, 0.25, chunk_size)
        road.mesh = road_mesh
        road.position = Vector3(0.0, 0.20, chunk_size * 0.5)
        var road_material: StandardMaterial3D = StandardMaterial3D.new()
        road_material.albedo_color = Color(0.12, 0.12, 0.13)
        road.material_override = road_material
        visual_root.add_child(road)
        var road_body: StaticBody3D = StaticBody3D.new()
        var road_collision: CollisionShape3D = CollisionShape3D.new()
        var road_shape: BoxShape3D = BoxShape3D.new()
        road_shape.size = road_mesh.size
        road_collision.shape = road_shape
        road_collision.position = road.position
        road_body.add_child(road_collision)
        chunk.add_child(road_body)
    return chunk

func _create_depot(depot_id: String, depot_position: Vector3) -> void:
    var depot: Area3D = Area3D.new()
    depot.name = depot_id.replace(" ", "")
    depot.position = depot_position
    var zone_shape: CollisionShape3D = CollisionShape3D.new()
    var zone_box: BoxShape3D = BoxShape3D.new()
    zone_box.size = Vector3(24.0, 4.0, 30.0)
    zone_shape.shape = zone_box
    depot.add_child(zone_shape)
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

func _on_depot_body_entered(body: Node3D, depot_id: String) -> void:
    if body is PhaseOneTruck:
        depot_entered.emit(depot_id, body as PhaseOneTruck)

func set_compass_target(depot_id: String) -> void:
    if not is_instance_valid(_arrow_root):
        return
    var target_z: float = -depot_spacing * 0.5 if depot_id == "Depot A" else depot_spacing * 0.5
    _arrow_root.look_at(Vector3(0.0, _arrow_root.global_position.y, target_z), Vector3.UP)

func _create_compass_arrow() -> void:
    _arrow_root = Node3D.new()
    _arrow_root.name = "RouteCompass3D"
    _arrow_root.position = Vector3(0.0, 5.5, 0.0)
    _truck.add_child(_arrow_root)
    var arrow: MeshInstance3D = MeshInstance3D.new()
    var cone: CylinderMesh = CylinderMesh.new()
    cone.top_radius = 0.0
    cone.bottom_radius = 0.7
    cone.height = 2.2
    arrow.mesh = cone
    arrow.rotation.x = -PI * 0.5
    var mat: StandardMaterial3D = StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.72, 0.08)
    mat.emission_enabled = true
    mat.emission = Color(0.8, 0.35, 0.02)
    arrow.material_override = mat
    _arrow_root.add_child(arrow)
    set_compass_target("Depot A")
