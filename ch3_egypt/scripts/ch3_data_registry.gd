extends RefCounted
class_name Ch3DataRegistry

# Nạp toàn bộ dữ liệu Chương 3 (thức uống, nâng cấp có trần sức mạnh, gia vị que/gung_infusion,
# 3 công thức pha chế + cooldown, Rượu Ủ Đất, Cọc Đá, quân địch + Voi Chiến, tiểu trùm, Imhotep và 9 màn).

const BEVERAGES_PATH: String = "res://ch3_egypt/data/ch3_beverages.json"
const ENEMIES_PATH: String = "res://ch3_egypt/data/ch3_enemies.json"
const STAGES_PATH: String = "res://ch3_egypt/data/ch3_stages.json"

var beverages: Dictionary = {}
var upgrade_rules: Dictionary = {}
var infusions: Dictionary = {}
var fusions: Dictionary = {}
var craft_cooldown: float = 14.0
var enemies: Dictionary = {}
var mini_bosses: Dictionary = {}
var boss_imhotep: Dictionary = {}
var maze_presets: Dictionary = {}
var grid_layouts: Dictionary = {}
var stages: Array = []
var audio_cfg: Dictionary = {}


func _init() -> void:
	load_all()


func load_all() -> void:
	beverages = {}
	upgrade_rules = {}
	infusions = {}
	fusions = {}
	craft_cooldown = 14.0
	enemies = {}
	mini_bosses = {}
	boss_imhotep = {}
	maze_presets = {}
	grid_layouts = {}
	stages = []
	audio_cfg = {}

	var bev_doc: Dictionary = _read_json_dict(BEVERAGES_PATH)
	if bev_doc.get("beverages") is Dictionary:
		beverages = (bev_doc["beverages"] as Dictionary).duplicate(true)
	if bev_doc.get("upgrade_rules") is Dictionary:
		upgrade_rules = (bev_doc["upgrade_rules"] as Dictionary).duplicate(true)
	if bev_doc.get("infusions") is Dictionary:
		infusions = (bev_doc["infusions"] as Dictionary).duplicate(true)
	if bev_doc.get("fusions") is Dictionary:
		fusions = (bev_doc["fusions"] as Dictionary).duplicate(true)
	craft_cooldown = float(bev_doc.get("craft_cooldown", 14.0))

	var enemy_doc: Dictionary = _read_json_dict(ENEMIES_PATH)
	if enemy_doc.get("enemies") is Dictionary:
		enemies = (enemy_doc["enemies"] as Dictionary).duplicate(true)
	if enemy_doc.get("mini_bosses") is Dictionary:
		mini_bosses = (enemy_doc["mini_bosses"] as Dictionary).duplicate(true)
	if enemy_doc.get("boss") is Dictionary:
		var boss_map: Dictionary = enemy_doc["boss"] as Dictionary
		if boss_map.get("imhotep") is Dictionary:
			boss_imhotep = (boss_map["imhotep"] as Dictionary).duplicate(true)

	var stage_doc: Dictionary = _read_json_dict(STAGES_PATH)
	if stage_doc.get("stages") is Array:
		stages = (stage_doc["stages"] as Array).duplicate(true)
	if stage_doc.get("maze_presets") is Dictionary:
		maze_presets = (stage_doc["maze_presets"] as Dictionary).duplicate(true)
	if stage_doc.get("grid_layouts") is Dictionary:
		grid_layouts = (stage_doc["grid_layouts"] as Dictionary).duplicate(true)
	if stage_doc.get("audio") is Dictionary:
		audio_cfg = (stage_doc["audio"] as Dictionary).duplicate(true)


func get_beverage(bev_id: String) -> Dictionary:
	if beverages.has(bev_id) and beverages[bev_id] is Dictionary:
		return beverages[bev_id] as Dictionary
	return {}


func get_infusion(inf_id: String) -> Dictionary:
	if infusions.has(inf_id) and infusions[inf_id] is Dictionary:
		return infusions[inf_id] as Dictionary
	return {}


func get_upgrade_multiplier(bev_id: String, rule_key: String, level: int) -> float:
	var overrides: Variant = upgrade_rules.get("capped_overrides", {})
	if overrides is Dictionary and (overrides as Dictionary).has(bev_id):
		var ov: Dictionary = (overrides as Dictionary)[bev_id] as Dictionary
		if ov.has(rule_key) and ov[rule_key] is Array:
			var ov_arr: Array = ov[rule_key] as Array
			return float(ov_arr[clampi(level - 1, 0, ov_arr.size() - 1)])
	var arr: Variant = upgrade_rules.get(rule_key, [1.0, 1.24, 1.48])
	if arr is Array and not (arr as Array).is_empty():
		var idx: int = clampi(level - 1, 0, (arr as Array).size() - 1)
		return float((arr as Array)[idx])
	return 1.0


func get_infusions_for_unit(bev_id: String, fusion_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for inf_id in infusions.keys():
		var icfg: Dictionary = infusions[inf_id] as Dictionary
		var ok: bool = false
		var tb: Variant = icfg.get("target_beverages", [])
		if tb is Array and (tb as Array).has(bev_id):
			ok = true
		if not ok and fusion_id != "":
			var tf: Variant = icfg.get("target_fusions", [])
			if tf is Array and (tf as Array).has(fusion_id):
				ok = true
		if ok:
			out.append(icfg.duplicate(true))
	return out


func find_fusion_recipe(bev_a: String, bev_b: String) -> Dictionary:
	if bev_a == "" or bev_b == "" or bev_a == bev_b:
		return {}
	for fid in fusions.keys():
		var fcfg: Dictionary = fusions[fid] as Dictionary
		var ing: Variant = fcfg.get("ingredients", [])
		if ing is Array and (ing as Array).size() == 2:
			var a: String = str((ing as Array)[0])
			var b: String = str((ing as Array)[1])
			if (a == bev_a and b == bev_b) or (a == bev_b and b == bev_a):
				return fcfg.duplicate(true)
	return {}


func get_fusions_for_beverage(bev_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fid in fusions.keys():
		var fcfg: Dictionary = fusions[fid] as Dictionary
		var ing: Variant = fcfg.get("ingredients", [])
		if ing is Array and (ing as Array).has(bev_id):
			out.append(fcfg.duplicate(true))
	return out


func get_enemy(enemy_id: String) -> Dictionary:
	if enemy_id == "imhotep":
		return boss_imhotep
	if mini_bosses.has(enemy_id) and mini_bosses[enemy_id] is Dictionary:
		return mini_bosses[enemy_id] as Dictionary
	if enemies.has(enemy_id) and enemies[enemy_id] is Dictionary:
		return enemies[enemy_id] as Dictionary
	return {}


func is_mini_boss_id(enemy_id: String) -> bool:
	return mini_bosses.has(enemy_id)


func get_maze_preset(preset_id: Variant) -> Dictionary:
	if preset_id == null:
		return {}
	var key: String = str(preset_id)
	if key == "" or not maze_presets.has(key):
		return {}
	if maze_presets[key] is Dictionary:
		return (maze_presets[key] as Dictionary).duplicate(true)
	return {}


func get_grid_layout(layout_name: String) -> Dictionary:
	if grid_layouts.has(layout_name) and grid_layouts[layout_name] is Dictionary:
		return (grid_layouts[layout_name] as Dictionary).duplicate(true)
	return {}


func get_stage_count() -> int:
	return stages.size()


func get_stage(level_num: int = 1) -> Dictionary:
	for s in stages:
		if s is Dictionary and int((s as Dictionary).get("level", 0)) == level_num:
			return (s as Dictionary).duplicate(true)
	if not stages.is_empty() and stages[0] is Dictionary:
		return (stages[0] as Dictionary).duplicate(true)
	return {}


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Ch3DataRegistry: Missing file %s" % path)
		return {}
	var raw: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed as Dictionary
	push_warning("Ch3DataRegistry: Invalid JSON in %s" % path)
	return {}
