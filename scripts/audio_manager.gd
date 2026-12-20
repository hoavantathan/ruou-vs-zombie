extends Node

signal mute_changed(is_muted: bool)
signal bgm_track_changed(resource_path: String)

const AUDIO_DIR: String = "res://assets/audio/"
const CH1_DEFAULT_BGM: String = "res://assets/audio/bgm_chuong_1.mp3"
const CH2_SPARTAN_MARCH_BGM: String = "res://assets/audio/the_spartan_march.mp3"
const CH2_LYRE_LAST_STAND_BGM: String = "res://assets/audio/the_lyre_s_last_stand.mp3"
const SUPPORTED_EXTENSIONS = ["mp3", "ogg", "wav"]
const DEFAULT_BGM_VOLUME_DB: float = -10.0

var is_muted: bool = false
var current_bgm_path: String = ""

var _bgm_player: AudioStreamPlayer = null
var _should_loop: bool = true
var _base_volume_db: float = DEFAULT_BGM_VOLUME_DB
var _is_ducked: bool = false
var _fade_tween: Tween = null

# Hàng đợi phát nối tiếp nhiều bài nhạc (dùng cho Màn 9 Chương 2: the_spartan_march -> the_lyre_s_last_stand)
var _bgm_sequence: Array[String] = []
var _sequence_index: int = -1
var _sequence_loop_last: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = DEFAULT_BGM_VOLUME_DB
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)


func play_chapter_bgm(chapter_number: int, volume_db: float = DEFAULT_BGM_VOLUME_DB) -> void:
	# Dọn sạch chế độ phát nối tiếp nếu rời từ Màn 9 về Menu hoặc chuyển chương
	if chapter_number == 2:
		if ResourceLoader.exists(CH2_SPARTAN_MARCH_BGM):
			play_bgm(CH2_SPARTAN_MARCH_BGM, volume_db, true, false)
			return
	var base_name: String = "bgm_chuong_%d" % chapter_number
	var resolved_path: String = _resolve_audio_path(base_name)
	if resolved_path == "" and chapter_number != 1:
		resolved_path = _resolve_audio_path("bgm_chuong_1")
	if resolved_path == "":
		push_warning("AudioManager: Không tìm thấy file nhạc nền cho '%s'. Game vẫn tiếp tục không có BGM." % base_name)
		return
	play_bgm(resolved_path, volume_db, true, false)


func play_stage_bgm(
	chapter_number: int,
	level_number: int,
	force_restart: bool = false,
	volume_db: float = DEFAULT_BGM_VOLUME_DB
) -> void:
	if chapter_number == 2:
		if level_number == 9:
			# Màn 9 Chương 2: phát hết the_spartan_march.mp3 (không lặp) rồi nối tiếp mượt sang the_lyre_s_last_stand.mp3 (lặp)
			var tracks: Array[String] = []
			if ResourceLoader.exists(CH2_SPARTAN_MARCH_BGM):
				tracks.append(CH2_SPARTAN_MARCH_BGM)
			if ResourceLoader.exists(CH2_LYRE_LAST_STAND_BGM):
				tracks.append(CH2_LYRE_LAST_STAND_BGM)
			if tracks.size() >= 2:
				play_bgm_sequence(tracks, true, volume_db, force_restart)
				return
			elif tracks.size() == 1:
				play_bgm(tracks[0], volume_db, true, force_restart)
				return
		elif ResourceLoader.exists(CH2_SPARTAN_MARCH_BGM):
			# Màn 1 đến Màn 8 Chương 2: phát vòng lặp the_spartan_march.mp3
			play_bgm(CH2_SPARTAN_MARCH_BGM, volume_db, true, force_restart)
			return
	play_chapter_bgm(chapter_number, volume_db)


func play_bgm_sequence(
	track_paths: Array[String],
	loop_last_track: bool = true,
	volume_db: float = DEFAULT_BGM_VOLUME_DB,
	force_restart: bool = true
) -> void:
	if _bgm_player == null or track_paths.is_empty():
		return

	var valid_tracks: Array[String] = []
	for p in track_paths:
		var resolved: String = _resolve_audio_path(p)
		if resolved != "":
			valid_tracks.append(resolved)
	if valid_tracks.is_empty():
		return

	var same_seq: bool = (valid_tracks.size() == _bgm_sequence.size())
	if same_seq:
		for i in range(valid_tracks.size()):
			if valid_tracks[i] != _bgm_sequence[i]:
				same_seq = false
				break

	_base_volume_db = volume_db
	if same_seq and not force_restart and _bgm_player.playing:
		_apply_effective_volume(false)
		return

	_bgm_sequence.assign(valid_tracks)
	_sequence_index = 0
	_sequence_loop_last = loop_last_track
	var should_loop_first: bool = (_bgm_sequence.size() == 1 and _sequence_loop_last)
	_start_track_internal(_bgm_sequence[0], should_loop_first, false)


func play_bgm_by_name(base_or_path: String, volume_db: float = DEFAULT_BGM_VOLUME_DB) -> void:
	var resolved_path: String = _resolve_audio_path(base_or_path)
	if resolved_path == "":
		push_warning("AudioManager: Không tìm thấy file nhạc nền cho '%s'. Game vẫn tiếp tục không có BGM." % base_or_path)
		return
	play_bgm(resolved_path, volume_db, true, false)


func play_bgm(
	resource_path: String,
	volume_db: float = DEFAULT_BGM_VOLUME_DB,
	loop_enabled: bool = true,
	force_restart: bool = false
) -> void:
	if _bgm_player == null:
		return

	# Thoát khỏi chế độ nối tiếp khi chuyển sang bài đơn (Menu / Màn 1-8 / Chương 1)
	_bgm_sequence.clear()
	_sequence_index = -1

	_base_volume_db = volume_db
	if current_bgm_path == resource_path and _bgm_player.playing and not force_restart:
		_should_loop = loop_enabled
		if _bgm_player.stream != null:
			_set_stream_loop(_bgm_player.stream, loop_enabled)
		_apply_effective_volume(false)
		return

	_start_track_internal(resource_path, loop_enabled, false)


func _start_track_internal(resource_path: String, loop_enabled: bool, fade_in: bool) -> void:
	if _bgm_player == null:
		return
	if not ResourceLoader.exists(resource_path):
		push_warning("AudioManager: File nhạc không tồn tại: %s" % resource_path)
		return

	var loaded: Resource = ResourceLoader.load(resource_path)
	if loaded == null or not (loaded is AudioStream):
		push_warning("AudioManager: Không thể tải AudioStream từ: %s" % resource_path)
		return

	_kill_fade_tween()
	_bgm_player.stop()

	var stream: AudioStream = (loaded as AudioStream).duplicate() as AudioStream
	if stream == null:
		stream = loaded as AudioStream
	_set_stream_loop(stream, loop_enabled)
	_should_loop = loop_enabled
	current_bgm_path = resource_path
	_bgm_player.stream = stream

	var target_db: float = _get_effective_volume_db()
	if fade_in:
		_bgm_player.volume_db = target_db - 10.0
		_bgm_player.play()
		_fade_tween = create_tween()
		_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fade_tween.tween_property(_bgm_player, "volume_db", target_db, 0.55)
	else:
		_bgm_player.volume_db = target_db
		_bgm_player.play()

	bgm_track_changed.emit(resource_path)


func set_bgm_ducked(ducked: bool) -> void:
	_is_ducked = ducked
	_apply_effective_volume(true)


func _get_effective_volume_db() -> float:
	return _base_volume_db - (5.0 if _is_ducked else 0.0)


func _apply_effective_volume(smooth: bool) -> void:
	if _bgm_player == null:
		return
	var target_db: float = _get_effective_volume_db()
	_kill_fade_tween()
	if smooth:
		_fade_tween = create_tween()
		_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fade_tween.tween_property(_bgm_player, "volume_db", target_db, 0.22)
	else:
		_bgm_player.volume_db = target_db


func _kill_fade_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func stop_bgm() -> void:
	_kill_fade_tween()
	_should_loop = false
	_bgm_sequence.clear()
	_sequence_index = -1
	current_bgm_path = ""
	if _bgm_player != null:
		_bgm_player.stop()


func set_muted(muted: bool) -> void:
	is_muted = muted
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, is_muted)
	mute_changed.emit(is_muted)


func toggle_mute() -> bool:
	set_muted(not is_muted)
	return is_muted


func _resolve_audio_path(base_or_path: String) -> String:
	if base_or_path.begins_with("res://") and ResourceLoader.exists(base_or_path):
		return base_or_path

	var stem: String = base_or_path
	if stem.begins_with(AUDIO_DIR):
		stem = stem.substr(AUDIO_DIR.length())
	stem = stem.get_basename()

	for ext in SUPPORTED_EXTENSIONS:
		var candidate: String = "%s%s.%s" % [AUDIO_DIR, stem, ext]
		if ResourceLoader.exists(candidate):
			return candidate

	return ""


func _set_stream_loop(stream: AudioStream, enabled: bool) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = enabled
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = enabled
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if enabled else AudioStreamWAV.LOOP_DISABLED


func _on_bgm_finished() -> void:
	if _bgm_player == null:
		return
	# Nếu đang trong chuỗi phát nối tiếp (Màn 9 Chương 2), chuyển mượt sang bài tiếp theo
	if not _bgm_sequence.is_empty() and _sequence_index >= 0 and (_sequence_index + 1) < _bgm_sequence.size():
		_sequence_index += 1
		var is_last: bool = (_sequence_index == _bgm_sequence.size() - 1)
		var loop_next: bool = is_last and _sequence_loop_last
		_start_track_internal(_bgm_sequence[_sequence_index], loop_next, true)
		return
	if _should_loop and _bgm_player.stream != null:
		_bgm_player.play()
