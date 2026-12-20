extends Node
class_name Ch3AudioController

# Bộ phát nhạc riêng cho Chương 3 (tách biệt hoàn toàn khỏi AudioManager của Chương 1-2):
# - Màn 1-8: xoay vòng & crossfade mượt giữa "Procession of the Nile.mp3" và "Procession of the Nile_1.mp3".
# - Màn 9 (Boss Imhotep): mở màn bằng "Procession of the Nile.mp3", chuyển pha 2 (hp <= 50%) sang "Rite of the Pharaoh.mp3" (loop).

const BGM_NILE_A: String = "res://ch3_egypt/audio/Procession of the Nile.mp3"
const BGM_NILE_B: String = "res://ch3_egypt/audio/Procession of the Nile_1.mp3"
const BGM_PHARAOH: String = "res://ch3_egypt/audio/Rite of the Pharaoh.mp3"
const NORMAL_VOLUME_DB: float = -6.5
const MAX_SAFE_VOLUME_DB: float = 0.0
const SILENT_VOLUME_DB: float = -42.0
const AUDIO_CONFIG_PATH: String = "user://ch3_audio.cfg"
const AUDIO_CONFIG_SECTION: String = "ch3_audio"
const DEFAULT_SFX_LINEAR: float = 0.80

var _player_a: AudioStreamPlayer = null
var _player_b: AudioStreamPlayer = null
var _active_slot: int = 0
var _is_boss_stage: bool = false
var _boss_phase2_triggered: bool = false
var _nile_index: int = 0
var _is_muted: bool = false
var _fade_tween: Tween = null
var _bgm_volume_linear: float = 0.4732
var _sfx_volume_linear: float = DEFAULT_SFX_LINEAR
var _sfx_bus_idx: int = -1
var _prev_sfx_bus_db: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx_bus_idx = AudioServer.get_bus_index("SFX")
	if _sfx_bus_idx >= 0:
		_prev_sfx_bus_db = AudioServer.get_bus_volume_db(_sfx_bus_idx)
	load_volume_settings()
	_player_a = AudioStreamPlayer.new()
	_player_a.name = "Ch3BgmA"
	add_child(_player_a)
	_player_b = AudioStreamPlayer.new()
	_player_b.name = "Ch3BgmB"
	add_child(_player_b)

	_player_a.finished.connect(func() -> void: _on_track_finished(0))
	_player_b.finished.connect(func() -> void: _on_track_finished(1))


func _exit_tree() -> void:
	if _sfx_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_sfx_bus_idx, _prev_sfx_bus_db)


func _target_volume_db() -> float:
	if _bgm_volume_linear <= 0.001:
		return -80.0
	return clampf(linear_to_db(_bgm_volume_linear), -80.0, MAX_SAFE_VOLUME_DB)


func get_bgm_volume_linear() -> float:
	return _bgm_volume_linear


func get_sfx_volume_linear() -> float:
	return _sfx_volume_linear


func get_bgm_volume_db() -> float:
	return _target_volume_db()


func get_sfx_volume_db() -> float:
	if _sfx_volume_linear <= 0.001:
		return -80.0
	return clampf(linear_to_db(_sfx_volume_linear), -80.0, MAX_SAFE_VOLUME_DB)


func load_volume_settings() -> void:
	var default_bgm: float = clampf(db_to_linear(NORMAL_VOLUME_DB), 0.0, 1.0)
	_bgm_volume_linear = default_bgm
	_sfx_volume_linear = DEFAULT_SFX_LINEAR
	var cfg := ConfigFile.new()
	if cfg.load(AUDIO_CONFIG_PATH) == OK:
		_bgm_volume_linear = clampf(float(cfg.get_value(AUDIO_CONFIG_SECTION, "bgm_volume", default_bgm)), 0.0, 1.0)
		_sfx_volume_linear = clampf(float(cfg.get_value(AUDIO_CONFIG_SECTION, "sfx_volume", DEFAULT_SFX_LINEAR)), 0.0, 1.0)
	_apply_sfx_bus_volume()


func save_volume_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(AUDIO_CONFIG_PATH)
	cfg.set_value(AUDIO_CONFIG_SECTION, "bgm_volume", _bgm_volume_linear)
	cfg.set_value(AUDIO_CONFIG_SECTION, "sfx_volume", _sfx_volume_linear)
	cfg.save(AUDIO_CONFIG_PATH)


func set_bgm_volume_linear(linear_val: float, persist: bool = true) -> void:
	_bgm_volume_linear = clampf(linear_val, 0.0, 1.0)
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var active_p: AudioStreamPlayer = _player_a if _active_slot == 0 else _player_b
	var idle_p: AudioStreamPlayer = _player_b if _active_slot == 0 else _player_a
	if active_p != null:
		active_p.volume_db = -80.0 if _is_muted else _target_volume_db()
	if idle_p != null and not idle_p.playing:
		idle_p.volume_db = -80.0
	if persist:
		save_volume_settings()


func set_sfx_volume_linear(linear_val: float, persist: bool = true) -> void:
	_sfx_volume_linear = clampf(linear_val, 0.0, 1.0)
	_apply_sfx_bus_volume()
	if persist:
		save_volume_settings()


func _apply_sfx_bus_volume() -> void:
	if _sfx_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_sfx_bus_idx, -80.0 if _is_muted else get_sfx_volume_db())


func set_muted(muted: bool) -> void:
	_is_muted = muted
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var active_p: AudioStreamPlayer = _player_a if _active_slot == 0 else _player_b
	var idle_p: AudioStreamPlayer = _player_b if _active_slot == 0 else _player_a
	if active_p != null:
		active_p.volume_db = -80.0 if _is_muted else _target_volume_db()
	if idle_p != null:
		idle_p.volume_db = -80.0
	_apply_sfx_bus_volume()


func start_stage_music(stage_num: int, muted: bool = false) -> void:
	_is_muted = muted
	_is_boss_stage = (stage_num == 9)
	_boss_phase2_triggered = false
	_nile_index = 0 if (stage_num % 2 == 1) else 1
	stop_all()

	var first_path: String = BGM_NILE_A if _is_boss_stage else (BGM_NILE_A if _nile_index == 0 else BGM_NILE_B)
	# Màn 9 pha 1 bật loop cho Procession of the Nile; Màn 1-8 tắt loop để hết bài tự xoay vòng sang bài còn lại
	_play_in_slot(0, first_path, _is_boss_stage, 0.0)


func start_menu_music(muted: bool = false) -> void:
	_is_muted = muted
	_is_boss_stage = false
	_boss_phase2_triggered = false
	if (_player_a != null and _player_a.playing) or (_player_b != null and _player_b.playing):
		set_muted(muted)
		return
	_nile_index = 0
	stop_all()
	_play_in_slot(0, BGM_NILE_A, false, 0.55)


func trigger_boss_phase_two() -> void:
	if not _is_boss_stage or _boss_phase2_triggered:
		return
	_boss_phase2_triggered = true
	var next_slot: int = 1 if _active_slot == 0 else 0
	_crossfade_to(next_slot, BGM_PHARAOH, true, 2.2)


func stop_all() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _player_a != null:
		_player_a.stop()
	if _player_b != null:
		_player_b.stop()


func _on_track_finished(slot: int) -> void:
	if slot != _active_slot:
		return
	if _is_boss_stage:
		return
	# Xoay vòng giữa Procession of the Nile.mp3 và Procession of the Nile_1.mp3
	_nile_index = 1 - _nile_index
	var next_path: String = BGM_NILE_A if _nile_index == 0 else BGM_NILE_B
	var next_slot: int = 1 if _active_slot == 0 else 0
	_crossfade_to(next_slot, next_path, false, 1.4)


func _load_stream(path: String, should_loop: bool) -> AudioStream:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	if not (res is AudioStream):
		return null
	var stream: AudioStream = (res as AudioStream).duplicate() as AudioStream
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = should_loop
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = should_loop
	return stream


func _play_in_slot(slot: int, path: String, should_loop: bool, fade_in: float) -> void:
	var stream: AudioStream = _load_stream(path, should_loop)
	if stream == null:
		return
	var target: AudioStreamPlayer = _player_a if slot == 0 else _player_b
	_active_slot = slot
	var target_db: float = _target_volume_db()
	target.stream = stream
	target.volume_db = -80.0 if _is_muted else (SILENT_VOLUME_DB if fade_in > 0.05 else target_db)
	target.play()
	if not _is_muted and fade_in > 0.05:
		_fade_tween = create_tween()
		_fade_tween.tween_property(target, "volume_db", target_db, fade_in)


func _crossfade_to(next_slot: int, path: String, should_loop: bool, duration: float) -> void:
	var stream: AudioStream = _load_stream(path, should_loop)
	if stream == null:
		return
	var old_player: AudioStreamPlayer = _player_a if _active_slot == 0 else _player_b
	var new_player: AudioStreamPlayer = _player_a if next_slot == 0 else _player_b
	_active_slot = next_slot

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	new_player.stream = stream
	new_player.volume_db = -80.0 if _is_muted else SILENT_VOLUME_DB
	new_player.play()

	if _is_muted:
		old_player.stop()
		return

	_fade_tween = create_tween()
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(new_player, "volume_db", _target_volume_db(), duration)
	if old_player.playing:
		_fade_tween.tween_property(old_player, "volume_db", SILENT_VOLUME_DB, duration)
		_fade_tween.chain().tween_callback(old_player.stop)
