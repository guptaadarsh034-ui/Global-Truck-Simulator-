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
    for action: StringName in [&"throttle", &"brake", &"steer_left", &"steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    for action: StringName in [&"gear_up", &"gear_down", &"toggle_camera", &"uncouple_trailer"]:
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
