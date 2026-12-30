class_name DeliveryZone
extends Area3D

signal truck_entered(zone_id: String)

@export var zone_id := "zone_01"
@export_enum("Pickup", "Dropoff") var zone_type := 0

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
    if body is HeavyTruck:
        truck_entered.emit(zone_id)
