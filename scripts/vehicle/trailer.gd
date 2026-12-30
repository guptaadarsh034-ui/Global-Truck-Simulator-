class_name PhaseOneTrailer
extends VehicleBody3D
signal coupling_changed(attached: bool)
signal impact_received(impulse: float)
@export var landing_gear_speed: float = 1.2
@export var landing_gear_lower_height: float = 0.0
@export var landing_gear_raised_height: float = 1.25\n@export_range(5000.0, 35000.0, 250.0) var cargo_mass_kg: float = 5000.0\n@export var empty_mass_kg: float = 5000.0\n@export var maximum_loaded_mass_kg: float = 35000.0
@onready var kingpin_area: Area3D = $KingpinArea
@onready var landing_gear_left: Node3D = $VisualRoot/LandingGearLeft
@onready var landing_gear_right: Node3D = $VisualRoot/LandingGearRight
@onready var landing_gear_left_collision: CollisionShape3D = $LandingGearLeftCollision
@onready var landing_gear_right_collision: CollisionShape3D = $LandingGearRightCollision
var attached_truck: PhaseOneTruck
var hitch_joint: ConeTwistJoint3D
var landing_gear_raised: bool = false
var _gear_height: float = 0.0

func _ready() -> void:
    add_to_group("active_trailer")
    kingpin_area.add_to_group("trailer_kingpin")
    mass = empty_mass_kg + cargo_mass_kg\n    cargo_mass_kg = clampf(cargo_mass_kg, 0.0, maximum_loaded_mass_kg - empty_mass_kg)
    center_of_mass = Vector3(0.0, -0.45, 0.0)
    contact_monitor = true
    max_contacts_reported = 8
    _gear_height = landing_gear_lower_height

func _physics_process(delta: float) -> void:
    var target: float = landing_gear_raised_height if landing_gear_raised else landing_gear_lower_height
    _gear_height = move_toward(_gear_height, target, landing_gear_speed * delta)
    landing_gear_left.position.y = _gear_height
    landing_gear_right.position.y = _gear_height
    landing_gear_left_collision.position.y = _gear_height - 0.4
    landing_gear_right_collision.position.y = _gear_height - 0.4

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
    for index: int in range(state.get_contact_count()):
        var impulse: float = state.get_contact_impulse(index).length()
        if impulse > 1500.0:
            impact_received.emit(impulse)

func set_cargo_load(total_cargo_kg: float) -> void:\n    cargo_mass_kg = clampf(total_cargo_kg, 0.0, maximum_loaded_mass_kg - empty_mass_kg)\n    mass = empty_mass_kg + cargo_mass_kg\n\nfunc attach_to_truck(truck: PhaseOneTruck) -> void:
    if attached_truck != null or truck == null:
        return
    if global_position.distance_to(truck.global_position) > 10.0:
        return
    attached_truck = truck
    landing_gear_raised = true
    hitch_joint = ConeTwistJoint3D.new()
    hitch_joint.name = "FifthWheelJoint"
    get_tree().current_scene.add_child(hitch_joint)
    hitch_joint.global_position = kingpin_area.global_position
    hitch_joint.node_a = hitch_joint.get_path_to(truck)
    hitch_joint.node_b = hitch_joint.get_path_to(self)
    hitch_joint.exclude_nodes_from_collision = true
    hitch_joint.swing_span = 0.20
    hitch_joint.twist_span = 0.12
    truck.set_trailer_attached(true)
    coupling_changed.emit(true)

func detach_from_truck() -> void:
    if attached_truck == null:
        return
    if is_instance_valid(hitch_joint):
        hitch_joint.queue_free()
    attached_truck.set_trailer_attached(false)
    attached_truck = null
    landing_gear_raised = false
    coupling_changed.emit(false)
