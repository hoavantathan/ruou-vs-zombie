extends Node

signal progress_changed

const SAVE_PATH: String = "user://save_progress.cfg"
const DATA_DIR: String = "res://data/"
const ENCYCLOPEDIA_PATH: String = "res://data/encyclopedia.json"
const CHAPTER_1_LEVEL_COUNT: int = 9
const CHAPTER_2_LEVEL_COUNT: int = 9
const CHAPTER_LEVEL_COUNTS: Dictionary = {
	1: CHAPTER_1_LEVEL_COUNT,
	2: CHAPTER_2_LEVEL_COUNT,
}

var current_chapter: int = 1
var current_level: int = 1
var unlocked_max_level: int = 1
var completed_levels: Array[int] = []
var unlocked_by_chapter: Dictionary = {1: 1, 2: 1}
var completed_by_chapter: Dictionary = {1: [], 2: []}
var discovered_entries: Array[String] = []
var chapter_2_unlocked: bool = false
var chapter_3_unlocked: bool = false
var intro_seen: bool = false
var story_seen_chapters: Array[int] = []

const CHAPTER_1_UNIT_UNLOCKS: Dictionary = {
	1: ["chum_u_men", "ruou_so_khai", "lu_dat_nung"],
	2: ["binh_ruou_vo"],
	6: ["gung_am", "que_hoi"],
	7: ["binh_ruou_tran_men"],
}

const CHAPTER_2_UNIT_UNLOCKS: Dictionary = {
	1: ["ruou_u_dat"],
	3: ["binh_thanh_loc"],
	6: ["ruou_le_nghi"],
}

const ALL_SELECTABLE_UNITS = [
	"chum_u_men",
	"ruou_so_khai",
	"lu_dat_nung",
	"binh_ruou_vo",
	"gung_am",
	"que_hoi",
	"binh_ruou_tran_men",
	"ruou_u_dat",
	"binh_thanh_loc",
	"ruou_le_nghi",
]

var _level_cache: Dictionary = {}
var _encyclopedia_cache: Dictionary = {}


func _ready() -> void:
	load_progress()


func get_chapter_level_count(chapter: int) -> int:
	return int(CHAPTER_LEVEL_COUNTS.get(chapter, CHAPTER_1_LEVEL_COUNT))


func load_progress() -> void:
	unlocked_max_level = 1
	completed_levels = []
	unlocked_by_chapter = {1: 1, 2: 1}
	completed_by_chapter = {1: [], 2: []}
	discovered_entries = []
	chapter_2_unlocked = false
	chapter_3_unlocked = false
	intro_seen = false
	story_seen_chapters = []

	var cfg := ConfigFile.new()
	var err: Error = cfg.load(SAVE_PATH)
	if err != OK:
		return

	for ch in CHAPTER_LEVEL_COUNTS.keys():
		var ch_num: int = int(ch)
		var max_count: int = get_chapter_level_count(ch_num)
		var section: String = "chapter_%d" % ch_num
		var ch_unlocked: int = clampi(int(cfg.get_value(section, "unlocked_max_level", 1)), 1, max_count)
		unlocked_by_chapter[ch_num] = ch_unlocked

		var ch_completed: Array[int] = []
		var raw_completed: Variant = cfg.get_value(section, "completed_levels", [])
		if raw_completed is Array:
			for item in raw_completed:
				var lvl: int = int(item)
				if lvl >= 1 and lvl <= max_count and not ch_completed.has(lvl):
					ch_completed.append(lvl)
		ch_completed.sort()
		completed_by_chapter[ch_num] = ch_completed

	unlocked_max_level = int(unlocked_by_chapter.get(1, 1))
	completed_levels.assign(completed_by_chapter.get(1, []))

	chapter_2_unlocked = bool(cfg.get_value("progress", "chapter_2_unlocked", false))
	chapter_3_unlocked = bool(cfg.get_value("progress", "chapter_3_unlocked", false))
	intro_seen = bool(cfg.get_value("ui", "intro_seen", false))

	var raw_story_seen: Variant = cfg.get_value("story", "seen_chapters", [])
	if raw_story_seen is Array:
		for ch_item in raw_story_seen:
			var ch_id: int = int(ch_item)
			if ch_id >= 1 and not story_seen_chapters.has(ch_id):
				story_seen_chapters.append(ch_id)

	var raw_discovered: Variant = cfg.get_value("encyclopedia", "discovered_entries", [])
	if raw_discovered is Array:
		for entry_item in raw_discovered:
			var eid: String = str(entry_item)
			if eid != "" and not discovered_entries.has(eid):
				discovered_entries.append(eid)
	if completed_levels.has(CHAPTER_1_LEVEL_COUNT):
		chapter_2_unlocked = true
	if is_level_completed(CHAPTER_2_LEVEL_COUNT, 2):
		chapter_3_unlocked = true


func save_progress() -> void:
	var cfg := ConfigFile.new()
	for ch in CHAPTER_LEVEL_COUNTS.keys():
		var ch_num: int = int(ch)
		var section: String = "chapter_%d" % ch_num
		cfg.set_value(section, "unlocked_max_level", int(unlocked_by_chapter.get(ch_num, 1)))
		cfg.set_value(section, "completed_levels", completed_by_chapter.get(ch_num, []))
	cfg.set_value("encyclopedia", "discovered_entries", discovered_entries)
	cfg.set_value("progress", "chapter_2_unlocked", chapter_2_unlocked)
	cfg.set_value("progress", "chapter_3_unlocked", chapter_3_unlocked)
	cfg.set_value("ui", "intro_seen", intro_seen)
	cfg.set_value("story", "seen_chapters", story_seen_chapters)
	var err: Error = cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("GameProgress: Không thể lưu tiến độ vào %s (err=%d)" % [SAVE_PATH, err])


func reset_progress() -> void:
	unlocked_max_level = 1
	completed_levels = []
	unlocked_by_chapter = {1: 1, 2: 1}
	completed_by_chapter = {1: [], 2: []}
	discovered_entries = []
	chapter_2_unlocked = false
	chapter_3_unlocked = false
	intro_seen = false
	story_seen_chapters = []
	current_chapter = 1
	current_level = 1
	save_progress()
	progress_changed.emit()


func is_chapter_story_seen(chapter: int) -> bool:
	return story_seen_chapters.has(chapter)


func mark_chapter_story_seen(chapter: int) -> void:
	if chapter < 1 or story_seen_chapters.has(chapter):
		return
	story_seen_chapters.append(chapter)
	save_progress()


func get_unlocked_units_for_stage(chapter: int, level: int, stage_available: Array[String]) -> Array[String]:
	var unlocked_set: Dictionary = {}
	var ch1_max_level: int = CHAPTER_1_LEVEL_COUNT if chapter >= 2 else maxi(level, get_unlocked_max_level(1))
	for req_lvl in CHAPTER_1_UNIT_UNLOCKS.keys():
		if int(req_lvl) <= ch1_max_level:
			for uid in CHAPTER_1_UNIT_UNLOCKS[req_lvl]:
				unlocked_set[str(uid)] = true

	if chapter >= 2:
		var ch2_max_level: int = maxi(level, get_unlocked_max_level(2))
		for req_lvl in CHAPTER_2_UNIT_UNLOCKS.keys():
			if int(req_lvl) <= ch2_max_level:
				for uid in CHAPTER_2_UNIT_UNLOCKS[req_lvl]:
					unlocked_set[str(uid)] = true

	for uid in stage_available:
		if uid != "" and uid != "linh_sparta":
			unlocked_set[uid] = true

	var ordered: Array[String] = []
	for uid in ALL_SELECTABLE_UNITS:
		if unlocked_set.has(uid):
			ordered.append(str(uid))
	for uid in stage_available:
		if uid != "" and uid != "linh_sparta" and not ordered.has(uid):
			ordered.append(uid)
	return ordered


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
		var result: Dictionary = (dict[entry_id] as Dictionary).duplicate(true)
		result["id"] = entry_id
		return result
	return {}


func get_unlocked_max_level(chapter: int = 1) -> int:
	return int(unlocked_by_chapter.get(chapter, 1))


func is_level_unlocked(level: int, chapter: int = 1) -> bool:
	return level >= 1 and level <= get_unlocked_max_level(chapter)


func is_level_completed(level: int, chapter: int = 1) -> bool:
	var arr: Variant = completed_by_chapter.get(chapter, [])
	return arr is Array and (arr as Array).has(level)


func get_completed_count(chapter: int = 1) -> int:
	var arr: Variant = completed_by_chapter.get(chapter, [])
	return (arr as Array).size() if arr is Array else 0


func select_level(chapter: int, level: int) -> void:
	current_chapter = clampi(chapter, 1, 2)
	current_level = clampi(level, 1, get_chapter_level_count(current_chapter))


func has_next_level(chapter: int, level: int) -> bool:
	return level < get_chapter_level_count(chapter)


func mark_level_completed(chapter: int, level: int) -> void:
	if not CHAPTER_LEVEL_COUNTS.has(chapter):
		return
	var max_count: int = get_chapter_level_count(chapter)
	var ch_completed: Array[int] = []
	var raw_arr: Variant = completed_by_chapter.get(chapter, [])
	if raw_arr is Array:
		for item in raw_arr:
			var v: int = int(item)
			if not ch_completed.has(v):
				ch_completed.append(v)
	if level >= 1 and level <= max_count and not ch_completed.has(level):
		ch_completed.append(level)
		ch_completed.sort()
	completed_by_chapter[chapter] = ch_completed

	var cur_unlocked: int = int(unlocked_by_chapter.get(chapter, 1))
	if level < max_count:
		unlocked_by_chapter[chapter] = maxi(cur_unlocked, level + 1)
	elif chapter == 1:
		chapter_2_unlocked = true
	elif chapter == 2:
		chapter_3_unlocked = true

	if chapter == 1:
		unlocked_max_level = int(unlocked_by_chapter.get(1, 1))
		completed_levels.assign(ch_completed)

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
		"is_tutorial": chapter == 1 and level == 1,
		"starting_ngu_coc": 0 if (chapter == 1 and level == 1) else 100,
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
