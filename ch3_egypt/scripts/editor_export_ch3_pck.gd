@tool
extends EditorScript

# Mở file này trong Godot Editor và nhấn Ctrl+Shift+X (File -> Run) để xuất nhanh docs/packs/chapter3.pck
# Đóng gói riêng toàn bộ res://ch3_egypt/ mà không chạm docs/index.pck của Chương 1-2.

const BUILDER_SCRIPT = preload("res://ch3_egypt/scripts/build_chapter3_pck.gd")


func _run() -> void:
	var res: Dictionary = BUILDER_SCRIPT.build_pack()
	if bool(res.get("ok", false)):
		print("[Chapter3 Pack] Exported %s (%.2f MB, %d files)" % [
			str(res.get("output_path", "")),
			float(res.get("bytes", 0)) / 1048576.0,
			int(res.get("file_count", 0)),
		])
	else:
		push_error("[Chapter3 Pack] Failed: %s" % str(res.get("error", "Unknown error")))
