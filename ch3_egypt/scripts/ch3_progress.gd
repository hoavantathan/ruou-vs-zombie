extends RefCounted
class_name Ch3Progress

# Quản lý tiến độ riêng cho 9 màn Chương 3 (lưu tại user://ch3_progress.cfg),
# hoàn toàn tách biệt khỏi user://save_progress.cfg của Chương 1 và Chương 2.

const SAVE_PATH: String = "user://ch3_progress.cfg"
const MAX_STAGES: int = 9

static func load_state() -> Dictionary:
	var state: Dictionary = {
		"unlocked_max": 1,
		"completed": [],
		"selected_stage": 1,
		"return_to_ch3": false,
	}
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return state
	state["unlocked_max"] = clampi(int(cfg.get_value("ch3", "unlocked_max", 1)), 1, MAX_STAGES)
	state["selected_stage"] = clampi(int(cfg.get_value("ch3", "selected_stage", 1)), 1, MAX_STAGES)
	state["return_to_ch3"] = bool(cfg.get_value("ch3", "return_to_ch3", false))
	var comp: Array[int] = []
	var raw_c: Variant = cfg.get_value("ch3", "completed", [])
	if raw_c is Array:
		for item in (raw_c as Array):
			var lv: int = int(item)
			if lv >= 1 and lv <= MAX_STAGES and not comp.has(lv):
				comp.append(lv)
	comp.sort()
	state["completed"] = comp
	return state


static func save_state(state: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("ch3", "unlocked_max", clampi(int(state.get("unlocked_max", 1)), 1, MAX_STAGES))
	cfg.set_value("ch3", "completed", state.get("completed", []))
	cfg.set_value("ch3", "selected_stage", clampi(int(state.get("selected_stage", 1)), 1, MAX_STAGES))
	cfg.set_value("ch3", "return_to_ch3", bool(state.get("return_to_ch3", false)))
	cfg.save(SAVE_PATH)


static func select_stage(level_num: int) -> void:
	var st: Dictionary = load_state()
	st["selected_stage"] = clampi(level_num, 1, MAX_STAGES)
	st["return_to_ch3"] = true
	save_state(st)


static func get_selected_stage() -> int:
	return int(load_state().get("selected_stage", 1))


static func consume_return_to_ch3() -> bool:
	var st: Dictionary = load_state()
	var flag: bool = bool(st.get("return_to_ch3", false))
	if flag:
		st["return_to_ch3"] = false
		save_state(st)
	return flag


static func mark_stage_completed(level_num: int) -> void:
	var st: Dictionary = load_state()
	var comp: Array[int] = []
	for item in (st.get("completed", []) as Array):
		var v: int = int(item)
		if not comp.has(v):
			comp.append(v)
	if level_num >= 1 and level_num <= MAX_STAGES and not comp.has(level_num):
		comp.append(level_num)
		comp.sort()
	st["completed"] = comp
	if level_num < MAX_STAGES:
		st["unlocked_max"] = maxi(int(st.get("unlocked_max", 1)), level_num + 1)
	save_state(st)


static func reset_progress() -> void:
	save_state({
		"unlocked_max": 1,
		"completed": [],
		"selected_stage": 1,
		"return_to_ch3": false,
	})
