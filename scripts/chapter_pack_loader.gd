extends Node

# Module nạp gói tài nguyên động cho các chương mở rộng (ưu tiên Chương 3: chapter3.pck).
# Tách biệt hoàn toàn khỏi Chương 1 và Chương 2:
# - Chỉ dùng ProjectSettings.load_resource_pack(..., false) để KHÔNG BAO GIỜ ghi đè tài nguyên Chương 1-2.
# - Trên Editor / bản local có sẵn res://ch3_egypt/: nhận diện sẵn sàng ngay, không tải lại.
# - Trên Web (HTML5): tự tải chapter3.pck bằng HTTPRequest, lưu vào user://packs/ rồi mount an toàn.

enum PackState {
	IDLE = 0,
	CHECKING = 1,
	DOWNLOADING = 2,
	MOUNTING = 3,
	READY = 4,
	FAILED = 5,
}

signal pack_status_changed(chapter_num: int, state: int, message: String, progress: float)
signal pack_ready(chapter_num: int, entry_scene_path: String)
signal pack_failed(chapter_num: int, reason: String)

const MAX_PACK_BYTES: int = 104857600 # 100 MB giới hạn mỗi file gói (.pck)
const USER_PACK_DIR: String = "user://packs"

const PACK_REGISTRY: Dictionary = {
	3: {
		"pack_id": "chapter3",
		"file_name": "chapter3.pck",
		"entry_scene": "res://ch3_egypt/scenes/ch3_stage.tscn",
		"sentinel_data": "res://ch3_egypt/data/ch3_stages.json",
		"web_urls": [
			"./packs/chapter3.pck",
			"./chapter3.pck",
		],
		"local_rel_paths": [
			"packs/chapter3.pck",
			"chapter3.pck",
			"docs/packs/chapter3.pck",
			"docs/chapter3.pck",
		],
	},
}

var _states: Dictionary = {}
var _messages: Dictionary = {}
var _progress: Dictionary = {}
var _mounted_sources: Dictionary = {}

var _http: HTTPRequest = null
var _active_download_chapter: int = 0
var _pending_web_urls: Array[String] = []
var _current_web_url: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for ch_key in PACK_REGISTRY.keys():
		var ch_num: int = int(ch_key)
		if is_pack_available(ch_num):
			_states[ch_num] = PackState.READY
			_progress[ch_num] = 1.0
			_mounted_sources[ch_num] = "local_fs"
			_messages[ch_num] = _tr("ready_local")
		else:
			_states[ch_num] = PackState.IDLE
			_progress[ch_num] = 0.0
			_messages[ch_num] = _tr("not_loaded")


func _process(_delta: float) -> void:
	if _http != null and _active_download_chapter > 0 and _states.get(_active_download_chapter, PackState.IDLE) == PackState.DOWNLOADING:
		var total: int = _http.get_body_size()
		var downloaded: int = _http.get_downloaded_bytes()
		if total > 0:
			var pct: float = clampf(float(downloaded) / float(total), 0.0, 0.99)
			var prev: float = float(_progress.get(_active_download_chapter, 0.0))
			if absf(pct - prev) >= 0.03:
				_progress[_active_download_chapter] = pct
				var mb_done: float = float(downloaded) / 1048576.0
				var mb_tot: float = float(total) / 1048576.0
				var msg: String = _tr("downloading_pct", {"pct": int(round(pct * 100.0)), "done": "%.1f" % mb_done, "total": "%.1f" % mb_tot})
				_messages[_active_download_chapter] = msg
				pack_status_changed.emit(_active_download_chapter, PackState.DOWNLOADING, msg, pct)


func get_pack_config(chapter_num: int) -> Dictionary:
	if PACK_REGISTRY.has(chapter_num):
		return PACK_REGISTRY[chapter_num] as Dictionary
	return {}


func is_pack_available(chapter_num: int) -> bool:
	var cfg: Dictionary = get_pack_config(chapter_num)
	if cfg.is_empty():
		return false
	var entry_scene: String = str(cfg.get("entry_scene", ""))
	var sentinel_data: String = str(cfg.get("sentinel_data", ""))
	return (entry_scene != "" and ResourceLoader.exists(entry_scene)) or (sentinel_data != "" and FileAccess.file_exists(sentinel_data))


func get_entry_scene(chapter_num: int) -> String:
	var cfg: Dictionary = get_pack_config(chapter_num)
	return str(cfg.get("entry_scene", ""))


func get_state(chapter_num: int) -> int:
	if is_pack_available(chapter_num):
		_states[chapter_num] = PackState.READY
		return PackState.READY
	return int(_states.get(chapter_num, PackState.IDLE))


func get_status_message(chapter_num: int) -> String:
	var st: int = get_state(chapter_num)
	if st == PackState.READY:
		var src: String = str(_mounted_sources.get(chapter_num, "local_fs"))
		if src == "local_fs":
			return _tr("ready_local")
		return _tr("ready_pck", {"source": src})
	var msg: String = str(_messages.get(chapter_num, ""))
	if msg == "":
		return _tr("not_loaded")
	return msg


func get_progress(chapter_num: int) -> float:
	if is_pack_available(chapter_num):
		return 1.0
	return float(_progress.get(chapter_num, 0.0))


func ensure_chapter_pack(chapter_num: int) -> void:
	var cfg: Dictionary = get_pack_config(chapter_num)
	if cfg.is_empty():
		_fail(chapter_num, _tr("unsupported_chapter", {"chapter": chapter_num}))
		return

	if _active_download_chapter == chapter_num and get_state(chapter_num) == PackState.DOWNLOADING:
		return

	_set_status(chapter_num, PackState.CHECKING, _tr("checking"), 0.05)

	# 1. Nếu tài nguyên Chương 3 đã có sẵn (Editor F5 hoặc đã mount trước đó) -> sẵn sàng ngay!
	if is_pack_available(chapter_num):
		if not _mounted_sources.has(chapter_num):
			_mounted_sources[chapter_num] = "local_fs"
		var ready_msg: String = get_status_message(chapter_num)
		_set_status(chapter_num, PackState.READY, ready_msg, 1.0)
		pack_ready.emit(chapter_num, get_entry_scene(chapter_num))
		return

	# 2. Thử nạp gói .pck cục bộ (user://packs/chapter3.pck, cạnh file chạy, docs/packs/chapter3.pck)
	var candidate_paths: Array[String] = _build_local_candidate_paths(cfg)
	for path in candidate_paths:
		if FileAccess.file_exists(path):
			if _try_mount_pack(chapter_num, path):
				return

	# 3. Trên bản Web (HTML5): tải chapter3.pck qua HTTPRequest từ ./packs/chapter3.pck (fallback ./chapter3.pck)
	if OS.has_feature("web"):
		_start_web_pack_download(chapter_num, cfg)
		return

	# 4. Fallback an toàn nếu chưa có file gói chapter3.pck
	var file_name: String = str(cfg.get("file_name", "chapter3.pck"))
	_fail(chapter_num, _tr("missing_local_pck", {"file": file_name}))


func _build_local_candidate_paths(cfg: Dictionary) -> Array[String]:
	var paths: Array[String] = []
	var file_name: String = str(cfg.get("file_name", "chapter3.pck"))
	paths.append("%s/%s" % [USER_PACK_DIR, file_name])

	var exe_dir: String = OS.get_executable_path().get_base_dir()
	var rels: Variant = cfg.get("local_rel_paths", [])
	if rels is Array:
		for r in rels:
			var rel_str: String = str(r)
			if exe_dir != "":
				var exe_candidate: String = exe_dir.path_join(rel_str)
				if not paths.has(exe_candidate):
					paths.append(exe_candidate)
			var res_candidate: String = "res://%s" % rel_str
			if not paths.has(res_candidate):
				paths.append(res_candidate)
	return paths


func _try_mount_pack(chapter_num: int, pack_path: String) -> bool:
	_set_status(chapter_num, PackState.MOUNTING, _tr("mounting", {"file": pack_path.get_file()}), 0.92)
	var f: FileAccess = FileAccess.open(pack_path, FileAccess.READ)
	if f == null:
		return false
	var byte_len: int = f.get_length()
	f.close()

	if byte_len <= 0:
		_fail(chapter_num, _tr("empty_pck", {"file": pack_path.get_file()}))
		return false
	if byte_len > MAX_PACK_BYTES:
		_fail(chapter_num, _tr("oversized_pck", {"file": pack_path.get_file()}))
		return false

	# replace_files = false đảm bảo gói Chương 3 KHÔNG BAO GIỜ ghi đè tài nguyên Chương 1 hoặc Chương 2
	var ok: bool = ProjectSettings.load_resource_pack(pack_path, false)
	if not ok:
		push_warning("ChapterPackLoader: ProjectSettings.load_resource_pack failed for %s" % pack_path)
		return false

	if not is_pack_available(chapter_num):
		push_warning("ChapterPackLoader: Pack mounted from %s but entry scene not found" % pack_path)
		return false

	_mounted_sources[chapter_num] = pack_path.get_file()
	_set_status(chapter_num, PackState.READY, _tr("ready_pck", {"source": pack_path.get_file()}), 1.0)
	pack_ready.emit(chapter_num, get_entry_scene(chapter_num))
	return true


func _start_web_pack_download(chapter_num: int, cfg: Dictionary) -> void:
	_pending_web_urls = []
	var raw_urls: Variant = cfg.get("web_urls", [])
	if raw_urls is Array:
		for u in raw_urls:
			_pending_web_urls.append(str(u))
	if _pending_web_urls.is_empty():
		_fail(chapter_num, _tr("web_download_failed", {"file": str(cfg.get("file_name", "chapter3.pck"))}))
		return

	_active_download_chapter = chapter_num
	_ensure_http_node()
	_request_next_web_url()


func _ensure_http_node() -> void:
	if _http != null and is_instance_valid(_http):
		return
	_http = HTTPRequest.new()
	_http.name = "PackHttpRequest"
	_http.timeout = 45.0
	_http.body_size_limit = MAX_PACK_BYTES
	add_child(_http)
	_http.request_completed.connect(_on_web_request_completed)


func _request_next_web_url() -> void:
	var ch: int = _active_download_chapter
	var cfg: Dictionary = get_pack_config(ch)
	var file_name: String = str(cfg.get("file_name", "chapter3.pck"))

	if _pending_web_urls.is_empty():
		_active_download_chapter = 0
		_fail(ch, _tr("web_download_failed", {"file": file_name}))
		return

	_current_web_url = _pending_web_urls.pop_front()
	_set_status(ch, PackState.DOWNLOADING, _tr("downloading_start", {"file": file_name}), 0.08)

	var err: Error = _http.request(_current_web_url)
	if err != OK:
		_request_next_web_url()


func _on_web_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var ch: int = _active_download_chapter
	if ch <= 0:
		return

	var cfg: Dictionary = get_pack_config(ch)
	var file_name: String = str(cfg.get("file_name", "chapter3.pck"))

	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300 or body.is_empty():
		# Thử URL dự phòng tiếp theo (ví dụ ./chapter3.pck sau ./packs/chapter3.pck)
		_request_next_web_url()
		return

	if body.size() > MAX_PACK_BYTES:
		_active_download_chapter = 0
		_fail(ch, _tr("oversized_pck", {"file": file_name}))
		return

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(USER_PACK_DIR))
	var save_path: String = "%s/%s" % [USER_PACK_DIR, file_name]
	var out_file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if out_file == null:
		_active_download_chapter = 0
		_fail(ch, _tr("write_failed", {"file": file_name}))
		return
	out_file.store_buffer(body)
	out_file.close()

	_active_download_chapter = 0
	if not _try_mount_pack(ch, save_path):
		_fail(ch, _tr("mount_failed", {"file": file_name}))


func _set_status(chapter_num: int, state: int, message: String, progress: float) -> void:
	_states[chapter_num] = state
	_messages[chapter_num] = message
	_progress[chapter_num] = progress
	pack_status_changed.emit(chapter_num, state, message, progress)


func _fail(chapter_num: int, reason: String) -> void:
	_set_status(chapter_num, PackState.FAILED, reason, 0.0)
	pack_failed.emit(chapter_num, reason)


func _is_en() -> bool:
	return LocaleManager != null and LocaleManager.get_language() == "en"


func _tr(key: String, args: Dictionary = {}) -> String:
	var en: bool = _is_en()
	var text: String = ""
	match key:
		"not_loaded":
			text = "Pack not loaded (chapter3.pck)" if en else "Chưa nạp gói (chapter3.pck)"
		"checking":
			text = "Checking Chapter 3 pack..." if en else "Đang kiểm tra gói Chương 3..."
		"ready_local":
			text = "Ready — Local Chapter 3 resources mounted (res://ch3_egypt/)" if en else "Sẵn sàng — Tài nguyên Chương 3 đã có sẵn (res://ch3_egypt/)"
		"ready_pck":
			text = "Ready — Mounted {source}" if en else "Sẵn sàng — Đã nạp gói {source}"
		"downloading_start":
			text = "Downloading {file}..." if en else "Đang tải gói {file}..."
		"downloading_pct":
			text = "Downloading chapter3.pck... {pct}% ({done}/{total} MB)" if en else "Đang tải chapter3.pck... {pct}% ({done}/{total} MB)"
		"mounting":
			text = "Mounting {file}..." if en else "Đang gắn gói {file}..."
		"missing_local_pck":
			text = "Pack {file} not found (expected docs/packs/{file}). Build the pack or run in Editor." if en else "Không tìm thấy gói {file} (cần tại docs/packs/{file}). Hãy đóng gói hoặc chạy trong Editor."
		"web_download_failed":
			text = "Network error or missing {file} on server (./packs/{file}). Check connection and retry." if en else "Lỗi mạng hoặc thiếu file {file} trên máy chủ (./packs/{file}). Kiểm tra mạng và thử lại."
		"empty_pck":
			text = "Invalid or empty pack file: {file}." if en else "File gói rỗng hoặc không hợp lệ: {file}."
		"oversized_pck":
			text = "Pack {file} exceeds the 100 MB per-file limit." if en else "Gói {file} vượt quá giới hạn 100 MB mỗi file."
		"write_failed":
			text = "Unable to cache {file} in local storage." if en else "Không thể lưu tạm {file} vào bộ nhớ cục bộ."
		"mount_failed":
			text = "Downloaded {file} but failed to mount Chapter 3 resources." if en else "Đã tải {file} nhưng không thể nạp tài nguyên Chương 3."
		"unsupported_chapter":
			text = "No pack configuration for Chapter {chapter}." if en else "Chưa có cấu hình gói cho Chương {chapter}."
		_:
			text = key

	for k in args.keys():
		text = text.replace("{%s}" % str(k), str(args[k]))
	return text
