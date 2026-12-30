extends Node

func _enter_tree() -> void:
    _bind_key(&"throttle", KEY_W)
    _bind_key(&"brake", KEY_S)
    _bind_key(&"steer_left", KEY_A)
    _bind_key(&"steer_right", KEY_D)
    _bind_key(&"gear_up", KEY_E)
    _bind_key(&"gear_down", KEY_Q)
    _bind_key(&"toggle_camera", KEY_C)
    _bind_key(&"uncouple_trailer", KEY_T)
    _bind_key(&"toggle_transmission", KEY_M)
    _bind_key(&"drive", KEY_1)
    _bind_key(&"neutral", KEY_2)
    _bind_key(&"reverse", KEY_3)\n    _bind_key(&"toggle_diff_lock", KEY_L)\n    _bind_key(&"toggle_high_beam", KEY_H)
    for action: StringName in [&"throttle", &"brake", &"steer_left", &"steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    for action: StringName in [&"gear_up", &"gear_down", &"toggle_camera", &"uncouple_trailer", &"toggle_transmission", &"drive", &"neutral", &"reverse", &"toggle_diff_lock", &"toggle_high_beam", &"signal_left", &"signal_right", &"hazard_lights"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)

func _bind_key(action: StringName, physical_key: int) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    for existing: InputEvent in InputMap.action_get_events(action):
        if existing is InputEventKey and (existing as InputEventKey).physical_keycode == physical_key:
            return
    var key_event: InputEventKey = InputEventKey.new()
    key_event.physical_keycode = physical_key
    InputMap.action_add_event(action, key_event)
