extends Node

signal progress_changed

const SAVE_PATH: String = "user://save_progress.cfg"
const DATA_DIR: String = "res://data/"
const ENCYCLOPEDIA_PATH: String = "res://data/encyclopedia.json"
const CHAPTER_1_LEVEL_COUNT: int = 9

var current_chapter: int = 1
var current_level: int = 1
var unlocked_max_level: int = 1
var completed_levels: Array[int] = []
var discovered_entries: Array[String] = []
var chapter_2_unlocked: bool = false
var intro_seen: bool = false

var _level_cache: Dictionary = {}
var _encyclopedia_cache: Dictionary = {}


func _ready() -> void:
	load_progress()


func load_progress() -> void:
	unlocked_max_level = 1
	completed_levels = []
	discovered_entries = []
	chapter_2_unlocked = false
	intro_seen = false

	var cfg := ConfigFile.new()
	var err: Error = cfg.load(SAVE_PATH)
	if err != OK:
		return

	unlocked_max_level = clampi(
		int(cfg.get_value("chapter_1", "unlocked_max_level", 1)),
		1,
		CHAPTER_1_LEVEL_COUNT
	)
	chapter_2_unlocked = bool(cfg.get_value("progress", "chapter_2_unlocked", false))
	intro_seen = bool(cfg.get_value("ui", "intro_seen", false))
	var raw_completed: Variant = cfg.get_value("chapter_1", "completed_levels", [])
	if raw_completed is Array:
		for item in raw_completed:
			var lvl: int = int(item)
			if lvl >= 1 and lvl <= CHAPTER_1_LEVEL_COUNT and not completed_levels.has(lvl):
				completed_levels.append(lvl)
	var raw_discovered: Variant = cfg.get_value("encyclopedia", "discovered_entries", [])
	if raw_discovered is Array:
		for entry_item in raw_discovered:
			var eid: String = str(entry_item)
			if eid != "" and not discovered_entries.has(eid):
				discovered_entries.append(eid)
	if completed_levels.has(CHAPTER_1_LEVEL_COUNT):
		chapter_2_unlocked = true


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("chapter_1", "unlocked_max_level", unlocked_max_level)
	cfg.set_value("chapter_1", "completed_levels", completed_levels)
	cfg.set_value("encyclopedia", "discovered_entries", discovered_entries)
	cfg.set_value("progress", "chapter_2_unlocked", chapter_2_unlocked)
	cfg.set_value("ui", "intro_seen", intro_seen)
	var err: Error = cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("GameProgress: Không thể lưu tiến độ vào %s (err=%d)" % [SAVE_PATH, err])


func reset_progress() -> void:
	unlocked_max_level = 1
	completed_levels = []
	discovered_entries = []
	chapter_2_unlocked = false
	intro_seen = false
	current_chapter = 1
	current_level = 1
	save_progress()
	progress_changed.emit()


func mark_intro_seen() -> void:
	if intro_seen:
		return
	intro_seen = true
	save_progress()


func is_discovered(entry_id: String) -> bool:
	return discovered_entries.has(entry_id)


func mark_discovered(entry_id: String) -> void:
	if entry_id == "" or discovered_entries.has(entry_id):
		return
	discovered_entries.append(entry_id)
	save_progress()


func load_encyclopedia() -> Dictionary:
	if not _encyclopedia_cache.is_empty():
		return _encyclopedia_cache
	if not FileAccess.file_exists(ENCYCLOPEDIA_PATH):
		push_warning("GameProgress: Không tìm thấy file từ điển %s" % ENCYCLOPEDIA_PATH)
		return {}
	var text: String = FileAccess.get_file_as_string(ENCYCLOPEDIA_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_encyclopedia_cache = parsed as Dictionary
	return _encyclopedia_cache


func get_encyclopedia_entry(entry_id: String) -> Dictionary:
	var dict: Dictionary = load_encyclopedia()
	if dict.has(entry_id) and dict[entry_id] is Dictionary:
		return (dict[entry_id] as Dictionary).duplicate(true)
	return {}


func is_level_unlocked(level: int) -> bool:
	return level >= 1 and level <= unlocked_max_level


func is_level_completed(level: int) -> bool:
	return completed_levels.has(level)


func get_completed_count() -> int:
	return completed_levels.size()


func select_level(chapter: int, level: int) -> void:
	current_chapter = maxi(1, chapter)
	current_level = clampi(level, 1, CHAPTER_1_LEVEL_COUNT)


func has_next_level(chapter: int, level: int) -> bool:
	if chapter == 1:
		return level < CHAPTER_1_LEVEL_COUNT
	return false


func mark_level_completed(chapter: int, level: int) -> void:
	if chapter != 1:
		return
	if level >= 1 and level <= CHAPTER_1_LEVEL_COUNT and not completed_levels.has(level):
		completed_levels.append(level)
		completed_levels.sort()
	if level < CHAPTER_1_LEVEL_COUNT:
		unlocked_max_level = maxi(unlocked_max_level, level + 1)
	else:
		chapter_2_unlocked = true
	save_progress()
	progress_changed.emit()


func get_level_data_path(chapter: int, level: int) -> String:
	return "%schuong_%d_man_%d.json" % [DATA_DIR, chapter, level]


func load_level_data(chapter: int, level: int) -> Dictionary:
	var path: String = get_level_data_path(chapter, level)
	if _level_cache.has(path):
		return (_level_cache[path] as Dictionary).duplicate(true)

	if not FileAccess.file_exists(path):
		push_warning("GameProgress: Không tìm thấy file dữ liệu màn %s" % path)
		return _build_fallback_level(chapter, level)

	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		push_warning("GameProgress: Lỗi phân tích JSON tại %s" % path)
		return _build_fallback_level(chapter, level)

	var dict: Dictionary = parsed as Dictionary
	_level_cache[path] = dict
	return dict.duplicate(true)


func _build_fallback_level(chapter: int, level: int) -> Dictionary:
	return {
		"chapter": chapter,
		"level": level,
		"title": "Chương %d - Màn %d" % [chapter, level],
		"subtitle": "Bảo vệ sân đình khỏi Zombie Cổ Đại",
		"is_tutorial": level == 1,
		"starting_ngu_coc": 0 if level == 1 else 100,
		"sky_drop_first_delay": 3.5,
		"sky_drop_interval": 6.0,
		"available_units": ["chum_u_men", "ruou_so_khai", "lu_dat_nung"],
		"intro_dialogue": {"enabled": false, "speaker": "Thần Nông", "text": ""},
		"waves": [
			{
				"name": "Đợt Cuối",
				"is_final": true,
				"banner": "ĐỢT TẤN CÔNG CUỐI CÙNG!",
				"delay_before": 4.0,
				"spawn_interval": 3.0,
				"zombies": [
					{"type": "zombie_co_dai", "row": 2, "speed": 19.0, "hp": 125},
					{"type": "zombie_co_dai", "row": 1, "speed": 19.0, "hp": 125},
					{"type": "zombie_co_dai", "row": 3, "speed": 19.0, "hp": 125},
				],
			}
		],
	}
