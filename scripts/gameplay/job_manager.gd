class_name PhaseOneJobManager
extends Node

signal job_started(route_text: String)
signal job_finished(payout: int, damage_percent: float)
signal cash_changed(cash: int)
signal trailer_changed(attached: bool)

@export var world_manager_path: NodePath
@export var trailer_scene: PackedScene
@export var starting_cash: int = 25000
@export var base_delivery_payout: int = 65000
@export var damage_penalty_per_percent: float = 420.0

var cash: int
var active_job: bool = false
var spawned_trailer: PhaseOneTrailer
var _truck: PhaseOneTruck
var _world: PhaseOneWorldManager
var _destination: String = "Depot B"

func _ready() -> void:
    cash = starting_cash
    _world = get_node_or_null(world_manager_path) as PhaseOneWorldManager
    if _world == null:
        push_error("JobManager requires a valid world_manager_path.")
        return
    _world.depot_entered.connect(_on_depot_entered)

func _physics_process(_delta: float) -> void:
    if active_job and is_instance_valid(_truck) and _truck.trailer_attached:
        if _world.is_truck_in_depot(_destination, _truck) and _truck.linear_velocity.length() < 2.0:
            _finish_delivery()

func _on_depot_entered(depot_id: String, truck: PhaseOneTruck) -> void:
    _truck = truck
    if not active_job and depot_id == "Depot A":
        _start_delivery()

func _start_delivery() -> void:
    if trailer_scene == null or not is_instance_valid(_truck):
        push_error("Assign trailer_scene and a valid truck.")
        return
    spawned_trailer = trailer_scene.instantiate() as PhaseOneTrailer
    if spawned_trailer == null:
        push_error("Trailer scene root must use trailer.gd.")
        return
    get_tree().current_scene.add_child(spawned_trailer)
    spawned_trailer.global_transform = _truck.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.15, 8.4))
    spawned_trailer.set_cargo_load(30000.0)\n    spawned_trailer.impact_received.connect(_on_trailer_impact)
    active_job = true
    _destination = "Depot B"
    _world.set_compass_target(_destination)
    _truck.cargo_damage_percent = 0.0
    job_started.emit("Depot A → Depot B")
    trailer_changed.emit(false)

func _finish_delivery() -> void:
    if not active_job or not is_instance_valid(_truck):
        return
    var damage: float = _truck.cargo_damage_percent
    var payout: int = maxi(0, int(round(float(base_delivery_payout) - damage * damage_penalty_per_percent)))
    cash += payout
    active_job = false
    _world.set_compass_target("Depot A")
    if is_instance_valid(spawned_trailer):
        spawned_trailer.detach_from_truck()
        spawned_trailer.queue_free()
    job_finished.emit(payout, damage)
    cash_changed.emit(cash)
    trailer_changed.emit(false)

func _on_trailer_impact(impulse: float) -> void:
    if is_instance_valid(_truck):
        _truck.register_impact(impulse)
