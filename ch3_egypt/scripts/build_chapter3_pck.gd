extends SceneTree

# Công cụ đóng gói riêng res://ch3_egypt/ thành docs/packs/chapter3.pck (KHÔNG chạm docs/index.pck).
# Tối ưu dung lượng < 100 MB: với ảnh/nhạc đã có file .import và tài nguyên nén tại .godot/imported/,
# chỉ đóng gói .import + .godot/imported/* (bỏ qua file PNG thô 5-7 MB/tấm giống cơ chế Export chuẩn của Godot 4).
# Chạy bằng CLI:
#   godot --headless --path . --script res://ch3_egypt/scripts/build_chapter3_pck.gd

const SOURCE_DIR: String = "res://ch3_egypt"
const OUTPUT_REL_PATH: String = "docs/packs/chapter3.pck"
const MAX_PACK_BYTES: int = 104857600 # 100 MB giới hạn mỗi gói

const EXCLUDED_FILES = [
	"res://ch3_egypt/scripts/build_chapter3_pck.gd",
	"res://ch3_egypt/scripts/editor_export_ch3_pck.gd",
]
const IMPORTED_MEDIA_EXTS = ["png", "jpg", "jpeg", "webp", "wav", "ogg", "mp3"]


func _init() -> void:
	var result: Dictionary = build_pack()
	if bool(result.get("ok", false)):
		print("Chapter3 PCK build SUCCESS: %s (%.2f MB, %d files, skipped_raw_media=%d)" % [
			str(result.get("output_path", "")),
			float(result.get("bytes", 0)) / 1048576.0,
			int(result.get("file_count", 0)),
			int(result.get("skipped_raw_media", 0)),
		])
		quit(0)
	else:
		printerr("Chapter3 PCK build FAILED: %s" % str(result.get("error", "Unknown error")))
		quit(1)


static func build_pack() -> Dictionary:
	var project_root: String = ProjectSettings.globalize_path("res://")
	var out_abs: String = project_root.path_join(OUTPUT_REL_PATH)
	var out_dir: String = out_abs.get_base_dir()
	var mk_err: Error = DirAccess.make_dir_recursive_absolute(out_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return {"ok": false, "error": "Cannot create output dir: %s (err=%d)" % [out_dir, mk_err]}

	var files_to_pack: Array[String] = []
	_collect_files(SOURCE_DIR, files_to_pack)
	if files_to_pack.is_empty():
		return {"ok": false, "error": "No files found inside %s" % SOURCE_DIR}

	var packer := PCKPacker.new()
	var start_err: Error = packer.pck_start(out_abs)
	if start_err != OK:
		return {"ok": false, "error": "PCKPacker.pck_start failed (err=%d)" % start_err}

	var packed_set: Dictionary = {}
	var count: int = 0
	var skipped_raw: int = 0

	for res_path in files_to_pack:
		if EXCLUDED_FILES.has(res_path):
			continue
		if packed_set.has(res_path):
			continue

		# Nếu là file ảnh/nhạc thô nhưng đã có .import + .godot/imported/* hợp lệ -> bỏ qua file thô để giữ .pck gọn dưới 100 MB!
		var ext: String = res_path.get_extension().to_lower()
		if IMPORTED_MEDIA_EXTS.has(ext):
			var imp_sidecar: String = "%s.import" % res_path
			if FileAccess.file_exists(imp_sidecar) and _has_valid_imported_dest(imp_sidecar):
				skipped_raw += 1
				continue

		var add_err: Error = packer.add_file(res_path, res_path)
		if add_err == OK:
			packed_set[res_path] = true
			count += 1

		if res_path.ends_with(".import"):
			var imported_paths: Array[String] = _extract_imported_dest_files(res_path)
			for imp_path in imported_paths:
				if not packed_set.has(imp_path) and FileAccess.file_exists(imp_path):
					if packer.add_file(imp_path, imp_path) == OK:
						packed_set[imp_path] = true
						count += 1

	var flush_err: Error = packer.flush(true)
	if flush_err != OK:
		return {"ok": false, "error": "PCKPacker.flush failed (err=%d)" % flush_err}

	var f: FileAccess = FileAccess.open(out_abs, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "Output file missing after flush: %s" % out_abs}
	var byte_size: int = f.get_length()
	f.close()

	if byte_size > MAX_PACK_BYTES:
		return {
			"ok": false,
			"error": "chapter3.pck exceeds 100 MB limit (%.2f MB)! Hãy mở project bằng Godot Editor (hoặc --import) để tạo .ctex nén trước khi xuất." % (float(byte_size) / 1048576.0),
			"output_path": out_abs,
			"bytes": byte_size,
			"file_count": count,
			"skipped_raw_media": skipped_raw,
		}

	return {
		"ok": true,
		"output_path": out_abs,
		"bytes": byte_size,
		"file_count": count,
		"skipped_raw_media": skipped_raw,
	}


static func _collect_files(dir_path: String, out_files: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var item: String = dir.get_next()
	while item != "":
		if item == "." or item == "..":
			item = dir.get_next()
			continue
		var full_path: String = "%s/%s" % [dir_path, item]
		if dir.current_is_dir():
			_collect_files(full_path, out_files)
		else:
			out_files.append(full_path)
		item = dir.get_next()
	dir.list_dir_end()


static func _has_valid_imported_dest(import_file_path: String) -> bool:
	var dests: Array[String] = _extract_imported_dest_files(import_file_path)
	if dests.is_empty():
		return false
	for p in dests:
		if not FileAccess.file_exists(p):
			return false
	return true


static func _extract_imported_dest_files(import_file_path: String) -> Array[String]:
	var results: Array[String] = []
	var cfg := ConfigFile.new()
	if cfg.load(import_file_path) != OK:
		return results
	var dest_files: Variant = cfg.get_value("deps", "dest_files", [])
	if dest_files is Array:
		for d in dest_files:
			var p: String = str(d)
			if p.begins_with("res://.godot/imported/"):
				results.append(p)
	return results
