extends Node3D
## Lightweight Himalayan roadside dressing for the existing Global Truck Simulator route.
## The existing WorldManager still owns streamed terrain, road collision, depots and delivery flow.

@export_range(600.0, 2400.0, 100.0) var route_length: float = 1800.0
@export_range(40, 240, 1) var pine_count: int = 150
@export_range(100, 900, 10) var grass_count: int = 420

var _rng := RandomNumberGenerator.new()
var _rock_material := _make_material(Color(0.30, 0.31, 0.30), 0.98)
var _rock_light_material := _make_material(Color(0.43, 0.42, 0.39), 0.98)
var _pine_material := _make_material(Color(0.055, 0.19, 0.12), 0.95)
var _trunk_material := _make_material(Color(0.22, 0.13, 0.075), 1.0)
var _grass_material := _make_material(Color(0.25, 0.39, 0.17), 1.0)
var _snow_material := _make_material(Color(0.88, 0.93, 0.96), 0.9)
var _asphalt_line_material := _make_material(Color(0.88, 0.83, 0.66), 0.8)
var _barrier_yellow := _make_material(Color(0.95, 0.65, 0.055), 0.72)
var _barrier_black := _make_material(Color(0.045, 0.05, 0.055), 0.85)
var _dhaba_wood := _make_material(Color(0.39, 0.20, 0.10), 0.9)
var _dhaba_roof := _make_material(Color(0.10, 0.23, 0.19), 0.85)
var _dhaba_sign := _make_material(Color(0.94, 0.72, 0.12), 0.7)

func _ready() -> void:
    _rng.seed = 8042026
    _build_lane_markings()
    _build_valley_barriers()
    _build_pines()
    _build_grass()
    _build_cliff()
    _build_snow_peaks()
    _build_dhaba()

func _make_material(color: Color, roughness_value: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness_value
    return material

func _add_box(parent: Node3D, box_size: Vector3, local_position: Vector3, material: Material, node_name: String) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = box_size
    var instance := MeshInstance3D.new()
    instance.name = node_name
    instance.mesh = mesh
    instance.material_override = material
    instance.position = local_position
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    parent.add_child(instance)
    return instance

func _add_multimesh(mesh: Mesh, material: Material, transforms: Array[Transform3D], node_name: String) -> void:
    if transforms.is_empty():
        return
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = mesh
    multimesh.instance_count = transforms.size()
    for index: int in range(transforms.size()):
        multimesh.set_instance_transform(index, transforms[index])
    var instance := MultiMeshInstance3D.new()
    instance.name = node_name
    instance.multimesh = multimesh
    instance.material_override = material
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    add_child(instance)

func _build_lane_markings() -> void:
    var dash_mesh := BoxMesh.new()
    dash_mesh.size = Vector3(0.16, 0.035, 4.8)
    var dashes: Array[Transform3D] = []
    var z := -route_length * 0.5
    while z <= route_length * 0.5:
        dashes.append(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.35, z)))
        z += 13.0
    _add_multimesh(dash_mesh, _asphalt_line_material, dashes, "BrokenCentreLine")
    _add_box(self, Vector3(0.13, 0.035, route_length), Vector3(-6.65, 0.35, 0.0), _asphalt_line_material, "LeftRoadEdge")
    _add_box(self, Vector3(0.13, 0.035, route_length), Vector3(6.65, 0.35, 0.0), _asphalt_line_material, "RightRoadEdge")

func _build_valley_barriers() -> void:
    var barrier_mesh := BoxMesh.new()
    barrier_mesh.size = Vector3(0.32, 0.82, 5.4)
    var yellow_transforms: Array[Transform3D] = []
    var black_transforms: Array[Transform3D] = []
    var post_mesh := CylinderMesh.new()
    post_mesh.top_radius = 0.09
    post_mesh.bottom_radius = 0.12
    post_mesh.height = 1.05
    var post_transforms: Array[Transform3D] = []
    var z := -route_length * 0.5
    var index := 0
    while z <= route_length * 0.5:
        var transform := Transform3D(Basis.IDENTITY, Vector3(8.15, 0.78, z))
        if index % 2 == 0:
            yellow_transforms.append(transform)
        else:
            black_transforms.append(transform)
        if index % 2 == 0:
            post_transforms.append(Transform3D(Basis.IDENTITY, Vector3(8.15, 0.55, z - 2.7)))
        z += 5.6
        index += 1
    _add_multimesh(barrier_mesh, _barrier_yellow, yellow_transforms, "YellowCrashBarrier")
    _add_multimesh(barrier_mesh, _barrier_black, black_transforms, "BlackCrashBarrier")
    _add_multimesh(post_mesh, _barrier_black, post_transforms, "CrashBarrierPosts")

func _build_pines() -> void:
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.13
    trunk_mesh.bottom_radius = 0.21
    trunk_mesh.height = 2.1
    var canopy_mesh := CylinderMesh.new()
    canopy_mesh.bottom_radius = 1.35
    canopy_mesh.top_radius = 0.0
    canopy_mesh.height = 5.0
    canopy_mesh.radial_segments = 7
    var trunk_transforms: Array[Transform3D] = []
    var canopy_transforms: Array[Transform3D] = []
    for index: int in range(pine_count):
        var side := -1.0 if index % 2 == 0 else 1.0
        var x := side * _rng.randf_range(10.5, 38.0)
        var z := _rng.randf_range(-route_length * 0.5, route_length * 0.5)
        trunk_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 1.05, z)))
        canopy_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 4.0, z)))
    _add_multimesh(trunk_mesh, _trunk_material, trunk_transforms, "InstancedPineTrunks")
    _add_multimesh(canopy_mesh, _pine_material, canopy_transforms, "InstancedPineCanopies")

func _build_grass() -> void:
    var grass_mesh := CylinderMesh.new()
    grass_mesh.bottom_radius = 0.13
    grass_mesh.top_radius = 0.0
    grass_mesh.height = 0.65
    grass_mesh.radial_segments = 4
    var transforms: Array[Transform3D] = []
    for index: int in range(grass_count):
        var side := -1.0 if index % 2 == 0 else 1.0
        var x := side * _rng.randf_range(7.5, 45.0)
        var z := _rng.randf_range(-route_length * 0.5, route_length * 0.5)
        transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.28, z)))
    _add_multimesh(grass_mesh, _grass_material, transforms, "InstancedRoadsideGrass")

func _build_cliff() -> void:
    for index: int in range(68):
        var rock_mesh := SphereMesh.new()
        rock_mesh.radius = 1.0
        rock_mesh.height = 2.0
        var rock := MeshInstance3D.new()
        rock.name = "CliffRock_%03d" % index
        rock.mesh = rock_mesh
        rock.material_override = _rock_material if index % 3 != 0 else _rock_light_material
        var x := -_rng.randf_range(13.0, 25.0)
        var y := _rng.randf_range(3.0, 13.0)
        var z := _rng.randf_range(-route_length * 0.5, route_length * 0.5)
        rock.position = Vector3(x, y, z)
        rock.scale = Vector3(_rng.randf_range(3.0, 8.0), _rng.randf_range(4.0, 12.0), _rng.randf_range(5.0, 12.0))
        rock.rotation = Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.2, 0.2))
        rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        add_child(rock)

func _build_snow_peaks() -> void:
    for index: int in range(11):
        var x := -180.0 + float(index) * 36.0
        var z := -route_length * 0.5 - 115.0 - _rng.randf_range(0.0, 80.0)
        var height := _rng.randf_range(65.0, 105.0)
        var radius := _rng.randf_range(30.0, 48.0)
        var mountain_mesh := CylinderMesh.new()
        mountain_mesh.bottom_radius = radius
        mountain_mesh.top_radius = 0.0
        mountain_mesh.height = height
        mountain_mesh.radial_segments = 6
        var mountain := MeshInstance3D.new()
        mountain.name = "HimalayanPeak_%02d" % index
        mountain.mesh = mountain_mesh
        mountain.material_override = _rock_light_material
        mountain.position = Vector3(x, height * 0.5 - 5.0, z)
        add_child(mountain)
        var snow_mesh := CylinderMesh.new()
        snow_mesh.bottom_radius = radius * 0.43
        snow_mesh.top_radius = 0.0
        snow_mesh.height = height * 0.36
        snow_mesh.radial_segments = 6
        var snow_cap := MeshInstance3D.new()
        snow_cap.name = "SnowCap_%02d" % index
        snow_cap.mesh = snow_mesh
        snow_cap.material_override = _snow_material
        snow_cap.position = Vector3(x, height * 0.78 - 4.0, z)
        add_child(snow_cap)

func _build_dhaba() -> void:
    var dhaba := Node3D.new()
    dhaba.name = "HimalayanRoadsideDhaba"
    dhaba.position = Vector3(19.0, 0.0, 325.0)
    add_child(dhaba)
    _add_box(dhaba, Vector3(8.0, 3.0, 6.0), Vector3(0.0, 1.5, 0.0), _dhaba_wood, "DhabaBuilding")
    _add_box(dhaba, Vector3(9.0, 0.35, 7.0), Vector3(0.0, 3.2, 0.0), _dhaba_roof, "DhabaRoof")
    _add_box(dhaba, Vector3(1.2, 2.0, 0.12), Vector3(1.2, 1.0, -3.08), _barrier_black, "DhabaDoor")
    _add_box(dhaba, Vector3(3.6, 0.85, 0.18), Vector3(0.0, 2.35, -3.12), _dhaba_sign, "DhabaSignBoard")
    var sign_text := Label3D.new()
    sign_text.name = "DhabaSignText"
    sign_text.text = "HIMALAYAN DHABA"
    sign_text.font_size = 48
    sign_text.pixel_size = 0.012
    sign_text.position = Vector3(0.0, 2.35, -3.24)
    sign_text.modulate = Color(0.12, 0.09, 0.04)
    dhaba.add_child(sign_text)
