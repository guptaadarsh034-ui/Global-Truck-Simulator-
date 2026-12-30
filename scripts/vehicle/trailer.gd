class_name PhaseOneTrailer
extends VehicleBody3D

signal coupling_changed(attached: bool)

@export var landing_gear_speed: float = 1.2
@export var landing_gear_lower_height: float = 0.0
@export var landing_gear_raised_height: float = 1.25

@onready var visual_root: Node3D = $VisualRoot
@onready var kingpin_area: Area3D = $KingpinArea
@onready var landing_gear_left: Node3D = $VisualRoot/LandingGearLeft
@onready var landing_gear_right: Node3D = $VisualRoot/LandingGearRight

var attached_truck: PhaseOneTruck
var hitch_joint: ConeTwistJoint3D
var landing_gear_raised: bool = false
var _gear_height: float = 0.0

func _ready() -> void:
    add_to_group("active_trailer")
    mass = 6500.0
    center_of_mass = Vector3(0.0, -0.45, 0.0)
    _gear_height = landing_gear_lower_height
    _set_landing_gear_visuals()

func _process(delta: float) -> void:
    var target: float = landing_gear_raised_height if landing_gear_raised else landing_gear_lower_height
    _gear_height = move_toward(_gear_height, target, landing_gear_speed * delta)
    _set_landing_gear_visuals()

func attach_to_truck(truck: PhaseOneTruck) -> void:
    if attached_truck != null or truck == null:
        return
    if global_position.distance_to(truck.global_position) > 7.0:
        return
    attached_truck = truck
    landing_gear_raised = true
    hitch_joint = ConeTwistJoint3D.new()
    hitch_joint.name = "FifthWheelJoint"
    get_tree().current_scene.add_child(hitch_joint)
    hitch_joint.global_position = kingpin_area.global_position
    hitch_joint.node_a = hitch_joint.get_path_to(truck)
    hitch_joint.node_b = hitch_joint.get_path_to(self)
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

func _set_landing_gear_visuals() -> void:
    if is_instance_valid(landing_gear_left):
        landing_gear_left.position.y = _gear_height
    if is_instance_valid(landing_gear_right):
        landing_gear_right.position.y = _gear_height
