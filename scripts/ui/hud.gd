class_name PhaseOneHUD
extends CanvasLayer

@export var truck_path: NodePath
@export var job_manager_path: NodePath

@onready var speed_label: Label = $RootPanel/Margin/VBox/SpeedLabel
@onready var rpm_label: Label = $RootPanel/Margin/VBox/RPMLabel
@onready var rpm_bar: ProgressBar = $RootPanel/Margin/VBox/RPMBar
@onready var gear_label: Label = $RootPanel/Margin/VBox/GearLabel
@onready var trailer_label: Label = $RootPanel/Margin/VBox/TrailerLabel
@onready var cash_label: Label = $RootPanel/Margin/VBox/CashLabel
@onready var route_label: Label = $RootPanel/Margin/VBox/RouteLabel

var _truck: PhaseOneTruck
var _jobs: PhaseOneJobManager

func _ready() -> void:
    _truck = get_node_or_null(truck_path) as PhaseOneTruck
    _jobs = get_node_or_null(job_manager_path) as PhaseOneJobManager
    if _truck != null:
        _truck.telemetry_changed.connect(_on_telemetry)
        _truck.trailer_status_changed.connect(_on_trailer_status)
    if _jobs != null:
        _jobs.cash_changed.connect(_on_cash_changed)
        _jobs.job_started.connect(_on_job_started)
        _jobs.job_finished.connect(_on_job_finished)
        cash_label.text = "CASH  ₹%d" % _jobs.cash

func _on_telemetry(speed_kmh: float, rpm: float, gear_text: String) -> void:
    speed_label.text = "SPEED  %03d km/h  |  %03d mph" % [roundi(speed_kmh), roundi(speed_kmh * 0.621371)]
    rpm_label.text = "ENGINE  %04d RPM" % roundi(rpm)
    rpm_bar.value = clampf(rpm / 2400.0 * 100.0, 0.0, 100.0)
    gear_label.text = "GEAR  %s" % gear_text

func _on_trailer_status(attached: bool) -> void:
    trailer_label.text = "TRAILER  ATTACHED" if attached else "TRAILER  NOT ATTACHED"

func _on_cash_changed(amount: int) -> void:
    cash_label.text = "CASH  ₹%d" % amount

func _on_job_started(route: String) -> void:
    route_label.text = "ROUTE  " + route

func _on_job_finished(payout: int, damage: float) -> void:
    route_label.text = "DELIVERED  +₹%d  |  DAMAGE %.1f%%" % [payout, damage]
