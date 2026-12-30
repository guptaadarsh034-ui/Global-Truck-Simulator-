class_name ProceduralDieselAudio
extends Node

@export var truck_path: NodePath = NodePath("..")
@export var engine_player_path: NodePath = NodePath("../EngineAudio")
@export var turbo_player_path: NodePath = NodePath("../TurboAudio")
@export var air_player_path: NodePath = NodePath("../AirBrakeAudio")
@export_range(8000.0, 48000.0, 1000.0) var mix_rate: float = 22050.0
@export_range(128, 2048, 64) var frames_per_update: int = 512

var _truck: PhaseOneTruck
var _engine_player: AudioStreamPlayer3D
var _turbo_player: AudioStreamPlayer3D
var _air_player: AudioStreamPlayer3D
var _engine_playback: AudioStreamGeneratorPlayback
var _turbo_playback: AudioStreamGeneratorPlayback
var _air_playback: AudioStreamGeneratorPlayback
var _engine_phase: float = 0.0
var _turbo_phase: float = 0.0
var _air_phase: float = 0.0

func _ready() -> void:
    _truck = get_node_or_null(truck_path) as PhaseOneTruck
    _engine_player = get_node_or_null(engine_player_path) as AudioStreamPlayer3D
    _turbo_player = get_node_or_null(turbo_player_path) as AudioStreamPlayer3D
    _air_player = get_node_or_null(air_player_path) as AudioStreamPlayer3D
    _engine_playback = _start_generator(_engine_player, 0.18)
    _turbo_playback = _start_generator(_turbo_player, 0.16)
    _air_playback = _start_generator(_air_player, 0.12)

func _start_generator(player: AudioStreamPlayer3D, buffer_seconds: float) -> AudioStreamGeneratorPlayback:
    if player == null:
        return null
    var generator := AudioStreamGenerator.new()
    generator.mix_rate = mix_rate
    generator.buffer_length = buffer_seconds
    player.stream = generator
    player.play()
    return player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta: float) -> void:
    if _truck == null:
        return
    _fill_engine()
    _fill_turbo()
    _fill_air_brake()

func _fill_engine() -> void:
    if _engine_playback == null:
        return
    var count: int = mini(_engine_playback.get_frames_available(), frames_per_update)
    if count <= 0:
        return
    var buffer := PackedVector2Array()
    buffer.resize(count)
    var rpm: float = maxf(_truck.engine_rpm, 500.0)
    var frequency: float = rpm / 60.0 * 3.0
    var amplitude: float = 0.08 + _truck._throttle * 0.16
    for i: int in range(count):
        _engine_phase = fposmod(_engine_phase + TAU * frequency / mix_rate, TAU)
        var sample: float = sin(_engine_phase) * 0.65 + sin(_engine_phase * 2.0) * 0.22 + sin(_engine_phase * 3.0) * 0.13
        buffer[i] = Vector2(sample * amplitude, sample * amplitude)
    _engine_playback.push_buffer(buffer)

func _fill_turbo() -> void:
    if _turbo_playback == null:
        return
    var count: int = mini(_turbo_playback.get_frames_available(), frames_per_update)
    if count <= 0:
        return
    var buffer := PackedVector2Array()
    buffer.resize(count)
    var frequency: float = 160.0 + _truck.engine_rpm * 0.22
    var amplitude: float = _truck._throttle * 0.035
    for i: int in range(count):
        _turbo_phase = fposmod(_turbo_phase + TAU * frequency / mix_rate, TAU)
        var sample: float = sin(_turbo_phase) * amplitude
        buffer[i] = Vector2(sample, sample)
    _turbo_playback.push_buffer(buffer)

func _fill_air_brake() -> void:
    if _air_playback == null:
        return
    var count: int = mini(_air_playback.get_frames_available(), frames_per_update)
    if count <= 0:
        return
    var buffer := PackedVector2Array()
    buffer.resize(count)
    var amplitude: float = 0.035 if _truck._brake > 0.72 else 0.0
    for i: int in range(count):
        _air_phase = fposmod(_air_phase + 0.173, TAU)
        var sample: float = sin(_air_phase * 71.0) * amplitude
        buffer[i] = Vector2(sample, sample)
    _air_playback.push_buffer(buffer)
