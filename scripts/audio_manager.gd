extends Node

signal mute_changed(is_muted: bool)

const AUDIO_DIR: String = "res://assets/audio/"
const SUPPORTED_EXTENSIONS = ["mp3", "ogg", "wav"]
const DEFAULT_BGM_VOLUME_DB: float = -10.0

var is_muted: bool = false
var current_bgm_path: String = ""

var _bgm_player: AudioStreamPlayer = null
var _should_loop: bool = true
var _base_volume_db: float = DEFAULT_BGM_VOLUME_DB
var _is_ducked: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = DEFAULT_BGM_VOLUME_DB
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)


func play_chapter_bgm(chapter_number: int, volume_db: float = DEFAULT_BGM_VOLUME_DB) -> void:
	var base_name: String = "bgm_chuong_%d" % chapter_number
	play_bgm_by_name(base_name, volume_db)


func play_bgm_by_name(base_or_path: String, volume_db: float = DEFAULT_BGM_VOLUME_DB) -> void:
	var resolved_path: String = _resolve_audio_path(base_or_path)
	if resolved_path == "":
		push_warning("AudioManager: Không tìm thấy file nhạc nền cho '%s'. Game vẫn tiếp tục không có BGM." % base_or_path)
		return
	play_bgm(resolved_path, volume_db)


func play_bgm(resource_path: String, volume_db: float = DEFAULT_BGM_VOLUME_DB) -> void:
	if _bgm_player == null:
		return

	# Nếu đúng bài đang phát thì chỉ cập nhật âm lượng, tránh khởi động lại nhạc khi bấm Chơi lại
	_base_volume_db = volume_db
	if current_bgm_path == resource_path and _bgm_player.playing:
		_bgm_player.volume_db = _base_volume_db - (5.0 if _is_ducked else 0.0)
		return

	if not ResourceLoader.exists(resource_path):
		push_warning("AudioManager: File nhạc không tồn tại: %s" % resource_path)
		return

	var loaded: Resource = ResourceLoader.load(resource_path)
	if loaded == null or not (loaded is AudioStream):
		push_warning("AudioManager: Không thể tải AudioStream từ: %s" % resource_path)
		return

	var stream: AudioStream = loaded as AudioStream
	_enable_stream_loop(stream)
	_should_loop = true
	current_bgm_path = resource_path
	_bgm_player.stream = stream
	_bgm_player.volume_db = _base_volume_db - (5.0 if _is_ducked else 0.0)
	_bgm_player.play()


func set_bgm_ducked(ducked: bool) -> void:
	_is_ducked = ducked
	if _bgm_player == null:
		return
	var target_db: float = _base_volume_db - (5.0 if _is_ducked else 0.0)
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_bgm_player, "volume_db", target_db, 0.22)


func stop_bgm() -> void:
	_should_loop = false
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


func _enable_stream_loop(stream: AudioStream) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD


func _on_bgm_finished() -> void:
	if _should_loop and _bgm_player != null and _bgm_player.stream != null:
		_bgm_player.play()
