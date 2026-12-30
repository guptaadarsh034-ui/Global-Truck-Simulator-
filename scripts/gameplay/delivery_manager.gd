extends Node

signal job_offered(job: Dictionary)
signal job_accepted(job: Dictionary)
signal delivery_completed(payout: int, damage_penalty: int)
signal money_changed(balance: int)

var balance := 25000
var active_job: Dictionary = {}
var has_active_job := false

func create_job(pickup_id: String, delivery_id: String, distance_km: float, cargo_name: String = "General Freight") -> Dictionary:
    var base := int(round(distance_km * 85.0))
    var job := {"pickup_id": pickup_id, "delivery_id": delivery_id, "distance_km": distance_km, "cargo": cargo_name, "base_payout": base, "accepted": false}
    job_offered.emit(job)
    return job

func accept_job(job: Dictionary) -> bool:
    if has_active_job or job.is_empty():
        return false
    active_job = job.duplicate(true)
    active_job["accepted"] = true
    has_active_job = true
    job_accepted.emit(active_job)
    return true

func complete_job(cargo_damage_percent: float) -> int:
    if not has_active_job:
        return 0
    var base := int(active_job.get("base_payout", 0))
    var penalty := int(round(base * clampf(cargo_damage_percent / 100.0, 0.0, 1.0) * 0.75))
    var payout := maxi(0, base - penalty)
    balance += payout
    has_active_job = false
    active_job.clear()
    money_changed.emit(balance)
    delivery_completed.emit(payout, penalty)
    return payout
