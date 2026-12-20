extends RefCounted
class_name Ch3Locale

# Trình đọc ngôn ngữ cục bộ riêng cho Chương 3 (nằm trọn trong res://ch3_egypt/data/ch3_locales.json).
# Đồng bộ ngôn ngữ với LocaleManager ("vi" / "en") mà không sửa data/locales.json của Chương 1-2.

const LOCALES_PATH: String = "res://ch3_egypt/data/ch3_locales.json"
const FALLBACK_LANG: String = "vi"

var _data: Dictionary = {}


func _init() -> void:
	reload()


func reload() -> void:
	_data = {}
	if not FileAccess.file_exists(LOCALES_PATH):
		return
	var raw: String = FileAccess.get_file_as_string(LOCALES_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		_data = parsed as Dictionary


func t(key: String, args: Dictionary = {}, lang_override: String = "") -> String:
	var lang: String = lang_override
	if lang == "":
		lang = FALLBACK_LANG
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			var lm: Node = tree.root.get_node_or_null("LocaleManager")
			if lm != null and lm.has_method("get_language"):
				lang = str(lm.call("get_language"))
	var val: Variant = _lookup(lang, key)
	if not (val is String) or str(val) == "":
		val = _lookup(FALLBACK_LANG, key)
	if not (val is String) or str(val) == "":
		return key
	var out: String = str(val)
	for k in args.keys():
		out = out.replace("{%s}" % str(k), str(args[k]))
	return out


func _lookup(lang: String, key: String) -> Variant:
	if not _data.has(lang):
		return null
	var cur: Variant = _data[lang]
	for part in key.split("."):
		if cur is Dictionary and (cur as Dictionary).has(part):
			cur = (cur as Dictionary)[part]
		else:
			return null
	return cur
