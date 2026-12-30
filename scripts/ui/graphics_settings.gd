class_name MobileGraphicsSettings
extends CanvasLayer

@export var world_manager_path: NodePath = NodePath("../WorldManager")
@export var sun_path: NodePath = NodePath("../DirectionalLight3D")

var _world_manager: PhaseOneWorldManager
var _sun: DirectionalLight3D
var _panel: PanelContainer
var _status: Label

const PROFILES: Dictionary = {
    "Low": {"scale": 0.65, "fps": 30, "shadows": false, "distance": 1},
    "Medium": {"scale": 0.75, "fps": 60, "shadows": true, "distance": 1},
    "High": {"scale": 0.88, "fps": 60, "shadows": true, "distance": 2},
    "Ultra": {"scale": 1.0, "fps": 60, "shadows": true, "distance": 3}
}

func _ready() -> void:
    _world_manager = get_node_or_null(world_manager_path) as PhaseOneWorldManager
    _sun = get_node_or_null(sun_path) as DirectionalLight3D
    _build_menu()
    apply_profile("Medium")
    _panel.visible = false

func _build_menu() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    var open_button := Button.new()
    open_button.text = "GRAPHICS"
    open_button.position = Vector2(16.0, 16.0)
    open_button.size = Vector2(112.0, 46.0)
    open_button.pressed.connect(_toggle_menu)
    root.add_child(open_button)
    _panel = PanelContainer.new()
    _panel.position = Vector2(16.0, 72.0)
    _panel.custom_minimum_size = Vector2(240.0, 260.0)
    root.add_child(_panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    _panel.add_child(column)
    var heading := Label.new()
    heading.text = "MOBILE GRAPHICS"
    column.add_child(heading)
    _status = Label.new()
    column.add_child(_status)
    for profile_name: String in ["Low", "Medium", "High", "Ultra"]:
        var profile_button := Button.new()
        profile_button.text = profile_name
        profile_button.pressed.connect(apply_profile.bind(profile_name))
        column.add_child(profile_button)
    var close_button := Button.new()
    close_button.text = "CLOSE"
    close_button.pressed.connect(_toggle_menu)
    column.add_child(close_button)

func _toggle_menu() -> void:
    _panel.visible = not _panel.visible

func apply_profile(profile_name: String) -> void:
    if not PROFILES.has(profile_name):
        return
    var settings: Dictionary = PROFILES[profile_name]
    var viewport: Viewport = get_viewport()
    viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR\n    viewport.scaling_3d_scale = float(settings["scale"])
    Engine.max_fps = int(settings["fps"])
    if _sun != null:
        _sun.shadow_enabled = bool(settings["shadows"])
        _sun.directional_shadow_max_distance = 80.0 + float(settings["distance"]) * 45.0
    if _world_manager != null:
        _world_manager.chunk_radius = int(settings["distance"])
        _world_manager.refresh_streaming()
    _status.text = "%s  |  %.0f%%  |  %d FPS" % [profile_name, float(settings["scale"]) * 100.0, int(settings["fps"])]
