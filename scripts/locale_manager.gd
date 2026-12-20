extends Node

signal language_changed(new_lang: String)

const LOCALES_PATH: String = "res://data/locales.json"
const SETTINGS_PATH: String = "user://settings.cfg"
const FALLBACK_LANG: String = "vi"
const SUPPORTED_LANGS = ["vi", "en"]

var current_lang: String = FALLBACK_LANG
var _locales: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_locales()
	_load_saved_language()


func _load_locales() -> void:
	_locales = {}
	if not FileAccess.file_exists(LOCALES_PATH):
		push_warning("LocaleManager: Không tìm thấy file ngôn ngữ %s" % LOCALES_PATH)
		return
	var raw_text: String = FileAccess.get_file_as_string(LOCALES_PATH)
	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed is Dictionary:
		_locales = parsed as Dictionary
	else:
		push_warning("LocaleManager: Lỗi phân tích JSON tại %s" % LOCALES_PATH)


func _load_saved_language() -> void:
	current_lang = FALLBACK_LANG
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	var saved: String = str(cfg.get_value("locale", "language", FALLBACK_LANG)).to_lower()
	if SUPPORTED_LANGS.has(saved):
		current_lang = saved


func _save_language() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("locale", "language", current_lang)
	var err: Error = cfg.save(SETTINGS_PATH)
	if err != OK:
		push_warning("LocaleManager: Không thể lưu ngôn ngữ vào %s (err=%d)" % [SETTINGS_PATH, err])


func get_language() -> String:
	return current_lang


func set_language(lang_code: String) -> void:
	var normalized: String = lang_code.strip_edges().to_lower()
	if not SUPPORTED_LANGS.has(normalized):
		normalized = FALLBACK_LANG
	if normalized == current_lang:
		return
	current_lang = normalized
	_save_language()
	language_changed.emit(current_lang)


func toggle_language() -> String:
	var next_lang: String = "en" if current_lang == "vi" else "vi"
	set_language(next_lang)
	return current_lang


func get_toggle_button_text() -> String:
	return "[VI] / EN" if current_lang == "vi" else "VI / [EN]"


func has_key(key: String, lang_code: String = "") -> bool:
	var target_lang: String = current_lang if lang_code == "" else lang_code
	var val: Variant = _lookup_nested(target_lang, key)
	if val is String and str(val) != "":
		return true
	if target_lang != FALLBACK_LANG:
		var fb: Variant = _lookup_nested(FALLBACK_LANG, key)
		return fb is String and str(fb) != ""
	return false


func t(key: String, args: Dictionary = {}) -> String:
	if key == "":
		return ""
	var result: Variant = _lookup_nested(current_lang, key)
	if not (result is String) or str(result) == "":
		if current_lang != FALLBACK_LANG:
			result = _lookup_nested(FALLBACK_LANG, key)
	if not (result is String) or str(result) == "":
		return key
	return _format_args(str(result), args)


func t_or(key: String, fallback_text: String, args: Dictionary = {}) -> String:
	if has_key(key):
		return t(key, args)
	return _format_args(fallback_text, args)


func _lookup_nested(lang_code: String, key: String) -> Variant:
	if not _locales.has(lang_code):
		return null
	var node: Variant = _locales[lang_code]
	var parts: PackedStringArray = key.split(".")
	for part in parts:
		if node is Dictionary and (node as Dictionary).has(part):
			node = (node as Dictionary)[part]
		else:
			return null
	return node


func _format_args(text: String, args: Dictionary) -> String:
	if args.is_empty():
		return text
	var formatted: String = text
	for k in args.keys():
		formatted = formatted.replace("{%s}" % str(k), str(args[k]))
	return formatted
