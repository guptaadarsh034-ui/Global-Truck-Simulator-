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
var _touch_root: Control
var _steering_pad: Control
var _left_button: Control
var _right_button: Control
var _steering_mode: int = 0

class TouchActionButton extends Control:
    var action_name: StringName
    var caption: String
    var held: bool = false
    var analog: bool = false

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP
        queue_redraw()

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch:
            var touch := event as InputEventScreenTouch
            held = touch.pressed
            if action_name != &"":
                if held:
                    Input.action_press(action_name, _strength_from_global(touch.position) if analog else 1.0)
                else:
                    Input.action_release(action_name)
            queue_redraw()
            accept_event()
        elif event is InputEventScreenDrag and held and analog:
            var drag := event as InputEventScreenDrag
            Input.action_press(action_name, _strength_from_global(drag.position))
            accept_event()
        elif event is InputEventMouseButton:
            var mouse := event as InputEventMouseButton
            held = mouse.pressed
            if action_name != &"":
                if held:
                    Input.action_press(action_name, _strength_from_global(mouse.position) if analog else 1.0)
                else:
                    Input.action_release(action_name)
            queue_redraw()
            accept_event()
        elif event is InputEventMouseMotion and held and analog:
            var motion := event as InputEventMouseMotion
            Input.action_press(action_name, _strength_from_global(motion.position))
            accept_event()

    func _strength_from_global(global_position: Vector2) -> float:
        var local_position: Vector2 = get_global_transform_with_canvas().affine_inverse() * global_position
        return clampf(1.0 - local_position.y / maxf(size.y, 1.0), 0.12, 1.0)

    func _draw() -> void:
        var center: Vector2 = size * 0.5
        var radius: float = minf(size.x, size.y) * 0.46
        draw_circle(center, radius, Color(0.05, 0.08, 0.12, 0.78 if not held else 0.95))
        draw_arc(center, radius, 0.0, TAU, 48, Color(0.85, 0.90, 1.0, 0.9), 3.0)
        var font: Font = ThemeDB.fallback_font
        var text_size: Vector2 = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
        draw_string(font, center - Vector2(text_size.x * 0.5, -6.0), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

class TouchSteeringZone extends Control:
    var active: bool = false
    var center_x: float = 0.0

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch:
            var touch := event as InputEventScreenTouch
            active = touch.pressed
            center_x = touch.position.x
            _apply_steering(0.0 if not active else 0.0)
            accept_event()
        elif event is InputEventScreenDrag and active:
            var drag := event as InputEventScreenDrag
            var normalized: float = clampf((drag.position.x - center_x) / maxf(size.x * 0.42, 1.0), -1.0, 1.0)
            _apply_steering(normalized)
            accept_event()
        elif event is InputEventMouseButton:
            var mouse := event as InputEventMouseButton
            active = mouse.pressed
            if not active:
                _apply_steering(0.0)
            accept_event()
        elif event is InputEventMouseMotion and active:
            var motion := event as InputEventMouseMotion
            _apply_steering(clampf((motion.position.x - size.x * 0.5) / maxf(size.x * 0.42, 1.0), -1.0, 1.0))

    func _apply_steering(value: float) -> void:
        if value < -0.08:
            Input.action_press("steer_left", absf(value))
            Input.action_release("steer_right")
        elif value > 0.08:
            Input.action_press("steer_right", absf(value))
            Input.action_release("steer_left")
        else:
            Input.action_release("steer_left")
            Input.action_release("steer_right")

    func _draw() -> void:
        draw_circle(size * 0.5, minf(size.x, size.y) * 0.44, Color(0.06, 0.10, 0.16, 0.38))
        draw_arc(size * 0.5, minf(size.x, size.y) * 0.44, 0.0, TAU, 48, Color(0.8, 0.9, 1.0, 0.65), 3.0)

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
    _build_touch_controls()

func _build_touch_controls() -> void:
    _touch_root = Control.new()
    _touch_root.name = "TouchControls"
    _touch_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _touch_root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(_touch_root)
    var viewport_size: Vector2 = get_viewport().get_visible_rect().size

    _left_button = _add_button("LEFT", &"steer_left", Vector2(34.0, viewport_size.y - 142.0), Vector2(82.0, 82.0))
    _right_button = _add_button("RIGHT", &"steer_right", Vector2(124.0, viewport_size.y - 142.0), Vector2(82.0, 82.0))
    _add_button("GAS", &"throttle", Vector2(viewport_size.x - 218.0, viewport_size.y - 154.0), Vector2(92.0, 92.0), true)
    _add_button("BRAKE", &"brake", Vector2(viewport_size.x - 112.0, viewport_size.y - 154.0), Vector2(92.0, 92.0), true)
    _add_button("GEAR +", &"gear_up", Vector2(viewport_size.x - 118.0, viewport_size.y - 264.0), Vector2(78.0, 64.0))
    _add_button("GEAR -", &"gear_down", Vector2(viewport_size.x - 210.0, viewport_size.y - 264.0), Vector2(78.0, 64.0))
    _add_button("D", &"drive", Vector2(viewport_size.x - 310.0, viewport_size.y - 94.0), Vector2(54.0, 54.0))
    _add_button("N", &"neutral", Vector2(viewport_size.x - 370.0, viewport_size.y - 94.0), Vector2(54.0, 54.0))
    _add_button("R", &"reverse", Vector2(viewport_size.x - 430.0, viewport_size.y - 94.0), Vector2(54.0, 54.0))
    _add_button("AUTO", &"toggle_transmission", Vector2(viewport_size.x - 280.0, 24.0), Vector2(76.0, 58.0))
    _add_button("CAM", &"toggle_camera", Vector2(viewport_size.x - 104.0, 24.0), Vector2(72.0, 58.0))
    _add_button("HITCH", &"uncouple_trailer", Vector2(viewport_size.x - 190.0, 24.0), Vector2(76.0, 58.0))\n    _add_button("DIFF", &"toggle_diff_lock", Vector2(viewport_size.x - 370.0, 24.0), Vector2(76.0, 58.0))\n    _add_button("BEAM", &"toggle_high_beam", Vector2(viewport_size.x - 460.0, 24.0), Vector2(76.0, 58.0))\n    _add_button("LEFT SIG", &"signal_left", Vector2(24.0, 24.0), Vector2(84.0, 52.0))\n    _add_button("RIGHT SIG", &"signal_right", Vector2(116.0, 24.0), Vector2(84.0, 52.0))
    _add_mode_button(viewport_size)

func _add_button(caption: String, action: StringName, button_position: Vector2, button_size: Vector2, analog: bool = false) -> TouchActionButton:
    var button := TouchActionButton.new()
    button.caption = caption
    button.action_name = action
    button.analog = analog
    button.position = button_position
    button.size = button_size
    _touch_root.add_child(button)
    return button

func _add_mode_button(viewport_size: Vector2) -> void:
    var button := TouchActionButton.new()
    button.caption = "STEER"
    button.action_name = &""
    button.position = Vector2(28.0, viewport_size.y - 236.0)
    button.size = Vector2(82.0, 58.0)
    button.gui_input.connect(_on_mode_button_input)
    _touch_root.add_child(button)

func _on_mode_button_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
        _cycle_steering_mode()
    elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
        _cycle_steering_mode()

func _cycle_steering_mode() -> void:
    _steering_mode = (_steering_mode + 1) % 3
    if _truck != null:
        _truck.set_steering_mode(_steering_mode)
    if _steering_pad != null:
        _steering_pad.visible = _steering_mode == 2
    if _left_button != null:
        _left_button.visible = _steering_mode == 0
    if _right_button != null:
        _right_button.visible = _steering_mode == 0
    if _steering_mode == 2 and _steering_pad == null:
        var viewport_size: Vector2 = get_viewport().get_visible_rect().size
        _steering_pad = TouchSteeringZone.new()
        _steering_pad.position = Vector2(30.0, viewport_size.y - 170.0)
        _steering_pad.size = Vector2(170.0, 140.0)
        _touch_root.add_child(_steering_pad)

func _on_telemetry(speed_kmh: float, rpm: float, gear_text: String) -> void:
    speed_label.text = "SPEED  %03d km/h" % roundi(speed_kmh)
    rpm_label.text = "ENGINE  %04d RPM" % roundi(rpm)
    rpm_bar.value = clampf(rpm / 2400.0 * 100.0, 0.0, 100.0)
    gear_label.text = "GEAR  " + gear_text

func _on_trailer_status(attached: bool) -> void:
    trailer_label.text = "TRAILER  ATTACHED" if attached else "TRAILER  NOT ATTACHED"

func _on_cash_changed(amount: int) -> void:
    cash_label.text = "CASH  ₹%d" % amount

func _on_job_started(route: String) -> void:
    route_label.text = "ROUTE  " + route

func _on_job_finished(payout: int, damage: float) -> void:
    route_label.text = "DELIVERED  +₹%d  |  DAMAGE %.1f%%" % [payout, damage]
