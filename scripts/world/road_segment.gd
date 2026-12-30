class_name RoadSegment
extends Node3D

@export var road_width := 12.0
@export var road_thickness := 0.35
@export var road_length := 120.0
@export var guardrail_height := 0.9
@export var material: Material

func _ready() -> void:
    var road := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(road_width, road_thickness, road_length)
    road.mesh = mesh
    road.position.y = -road_thickness * 0.5
    if material:
        road.material_override = material
    add_child(road)
    var body := StaticBody3D.new()
    body.name = "RoadCollision"
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = mesh.size
    collision.shape = shape
    collision.position = road.position
    body.add_child(collision)
    add_child(body)
    for side in [-1.0, 1.0]:
        var rail := MeshInstance3D.new()
        var rail_mesh := BoxMesh.new()
        rail_mesh.size = Vector3(0.14, 0.14, road_length)
        rail.mesh = rail_mesh
        rail.position = Vector3(side * (road_width * 0.5 + 0.45), guardrail_height, 0.0)
        add_child(rail)
