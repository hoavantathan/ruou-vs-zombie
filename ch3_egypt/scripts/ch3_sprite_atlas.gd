extends RefCounted
class_name Ch3SpriteAtlas

# Trình cắt frame, tách nền (green-screen & white-bg flood-fill) và chuẩn hóa chân đế (bottom-aligned opaque bounds)
# riêng cho Chương 3. Tách biệt hoàn toàn khỏi Chương 1-2.
# Nhờ cắt sát khung hình thực (opaque bbox) theo tỷ lệ chuẩn, mọi quân địch/tiểu trùm/Boss
# có chiều cao đồng đều theo chiều cao ô lưới và bàn chân bám sát bóng đổ mặt đất.

const DEFAULT_MAX_FRAME_PX: int = 136

var _single_cache: Dictionary = {}
var _sheet_cache: Dictionary = {}


func get_background_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _single_cache.has(path):
		return _single_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			_single_cache[path] = res as Texture2D
			return res as Texture2D
	_single_cache[path] = null
	return null


func get_single_sprite(path: String, chroma_key: String = "green", max_px: int = 112) -> Texture2D:
	var key: String = "%s|%s|%d" % [path, chroma_key, max_px]
	if _single_cache.has(key):
		return _single_cache[key] as Texture2D
	var raw_tex: Texture2D = _load_raw_texture(path)
	if raw_tex == null:
		_single_cache[key] = null
		return null
	var img: Image = raw_tex.get_image()
	if img == null or img.is_empty():
		_single_cache[key] = null
		return null
	img = _downscale_image(img, max_px)
	_apply_keying(img, chroma_key)
	img = _trim_transparent_margins(img, 2)
	var out_tex: Texture2D = ImageTexture.create_from_image(img)
	_single_cache[key] = out_tex
	return out_tex


func get_cropped_sprite(
	path: String,
	crop_rect: Rect2i,
	chroma_key: String = "green",
	max_px: int = 112
) -> Texture2D:
	return get_cropped_atlas_texture(path, crop_rect, chroma_key, max_px)


func get_cropped_atlas_texture(
	path: String,
	crop_rect: Rect2i,
	chroma_key: String = "green",
	max_px: int = 128
) -> AtlasTexture:
	var key: String = "%s|atlas:%d,%d,%d,%d|%s|%d" % [
		path,
		crop_rect.position.x,
		crop_rect.position.y,
		crop_rect.size.x,
		crop_rect.size.y,
		chroma_key,
		max_px,
	]
	if _single_cache.has(key):
		return _single_cache[key] as AtlasTexture
	if path == "" or not ResourceLoader.exists(path):
		_single_cache[key] = null
		return null
	var raw_tex: Texture2D = _load_raw_texture(path)
	if raw_tex == null:
		_single_cache[key] = null
		return null
	var full_img: Image = raw_tex.get_image()
	if full_img == null or full_img.is_empty():
		_single_cache[key] = null
		return null
	var img_bounds := Rect2i(0, 0, full_img.get_width(), full_img.get_height())
	var safe_rect: Rect2i = crop_rect.intersection(img_bounds)
	if safe_rect.size.x <= 4 or safe_rect.size.y <= 4:
		safe_rect = img_bounds
	var cropped: Image = full_img.get_region(safe_rect)
	cropped = _downscale_image(cropped, max_px)
	_apply_keying(cropped, chroma_key)
	cropped = _trim_transparent_margins(cropped, 2)
	var img_tex: ImageTexture = ImageTexture.create_from_image(cropped)
	var atlas := AtlasTexture.new()
	atlas.atlas = img_tex
	atlas.region = Rect2(Vector2.ZERO, Vector2(float(cropped.get_width()), float(cropped.get_height())))
	atlas.filter_clip = true
	_single_cache[key] = atlas
	return atlas


func get_sheet_frame(
	path: String,
	h_frames: int,
	v_frames: int,
	row_idx: int,
	col_idx: int,
	chroma_key: String = "green",
	max_frame_px: int = DEFAULT_MAX_FRAME_PX
) -> Texture2D:
	var sheet_key: String = "%s|%dx%d|%s|%d" % [path, h_frames, v_frames, chroma_key, max_frame_px]
	if not _sheet_cache.has(sheet_key):
		_sheet_cache[sheet_key] = _slice_sheet(path, maxi(1, h_frames), maxi(1, v_frames), chroma_key, max_frame_px)
	var grid: Array = _sheet_cache[sheet_key] as Array
	if grid.is_empty():
		return null
	var r: int = clampi(row_idx, 0, grid.size() - 1)
	var row_arr: Array = grid[r] as Array
	if row_arr.is_empty():
		return null
	var c: int = clampi(col_idx, 0, row_arr.size() - 1)
	return row_arr[c] as Texture2D


func audit_sprite_frames(beverages_cfg: Dictionary, enemies_cfg: Dictionary, mini_bosses_cfg: Dictionary, boss_cfg: Dictionary) -> Array[String]:
	var warnings: Array[String] = []
	for bev_id in beverages_cfg.keys():
		var cfg: Dictionary = beverages_cfg[bev_id] as Dictionary
		var p: String = str(cfg.get("sprite_path", ""))
		if p != "" and not ResourceLoader.exists(p):
			warnings.append("Missing beverage sprite: %s" % p)

	var all_units: Array[Dictionary] = []
	for eid in enemies_cfg.keys():
		all_units.append(enemies_cfg[eid] as Dictionary)
	for mid in mini_bosses_cfg.keys():
		all_units.append(mini_bosses_cfg[mid] as Dictionary)
	if not boss_cfg.is_empty():
		all_units.append(boss_cfg)

	for ucfg in all_units:
		var uid: String = str(ucfg.get("id", "unknown"))
		var sp: String = str(ucfg.get("sprite_path", ""))
		var hf: int = int(ucfg.get("h_frames", 4))
		var vf: int = int(ucfg.get("v_frames", 4))
		if sp == "" or not ResourceLoader.exists(sp):
			warnings.append("Missing sprite for %s: %s" % [uid, sp])
			continue
		if hf != 4 or vf != 4:
			warnings.append("%s (%s): %dx%d frames (khác chuẩn 4x4 — đã ánh xạ an toàn)" % [uid, sp.get_file(), hf, vf])
	return warnings


func _load_raw_texture(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	return res as Texture2D if res is Texture2D else null


func _slice_sheet(path: String, h_frames: int, v_frames: int, chroma_key: String, max_frame_px: int) -> Array:
	var result: Array = []
	var raw_tex: Texture2D = _load_raw_texture(path)
	if raw_tex == null:
		return result
	var full_img: Image = raw_tex.get_image()
	if full_img == null or full_img.is_empty():
		return result

	var fw: int = int(floor(float(full_img.get_width()) / float(h_frames)))
	var fh: int = int(floor(float(full_img.get_height()) / float(v_frames)))
	if fw <= 4 or fh <= 4:
		return result

	# Cắt & tách nền từng frame, đồng thời tìm bounding box chung theo hàng walk (hàng 0) để đồng nhất chiều cao hiển thị
	var raw_rows: Array = []
	for r in range(v_frames):
		var row_imgs: Array = []
		for c in range(h_frames):
			var region := Rect2i(c * fw, r * fh, fw, fh)
			var cell_img: Image = full_img.get_region(region)
			cell_img = _downscale_image(cell_img, max_frame_px)
			_apply_keying(cell_img, chroma_key)
			# Cắt sát vùng pixel thực để tỷ lệ scale theo ô lưới luôn chuẩn xác & bàn chân chạm đáy texture
			cell_img = _trim_transparent_margins(cell_img, 2)
			row_imgs.append(ImageTexture.create_from_image(cell_img))
		raw_rows.append(row_imgs)
	return raw_rows


func _trim_transparent_margins(img: Image, pad: int = 2) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var min_x: int = w
	var min_y: int = h
	var max_x: int = -1
	var max_y: int = -1

	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.14:
				if x < min_x:
					min_x = x
				if x > max_x:
					max_x = x
				if y < min_y:
					min_y = y
				if y > max_y:
					max_y = y

	if max_x < min_x or max_y < min_y:
		return img

	min_x = maxi(0, min_x - pad)
	min_y = maxi(0, min_y - pad)
	max_x = mini(w - 1, max_x + pad)
	max_y = mini(h - 1, max_y + pad)
	return img.get_region(Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1))


func _downscale_image(img: Image, max_side: int) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w <= max_side and h <= max_side:
		var copy_img: Image = img.duplicate() as Image
		if copy_img.get_format() != Image.FORMAT_RGBA8:
			copy_img.convert(Image.FORMAT_RGBA8)
		return copy_img
	var scale_f: float = float(max_side) / float(maxi(w, h))
	var nw: int = maxi(8, int(round(float(w) * scale_f)))
	var nh: int = maxi(8, int(round(float(h) * scale_f)))
	var resized: Image = img.duplicate() as Image
	if resized.get_format() != Image.FORMAT_RGBA8:
		resized.convert(Image.FORMAT_RGBA8)
	resized.resize(nw, nh, Image.INTERPOLATE_BILINEAR)
	return resized


func _apply_keying(img: Image, chroma_key: String) -> void:
	if chroma_key == "none":
		return
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w <= 2 or h <= 2:
		return

	if chroma_key == "green":
		for y in range(h):
			for x in range(w):
				var p: Color = img.get_pixel(x, y)
				if p.a <= 0.02:
					continue
				var max_rb: float = maxf(p.r, p.b)
				var g_dom: float = p.g - max_rb
				if p.g > 0.44 and g_dom > 0.20:
					img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				elif p.g > 0.36 and g_dom > 0.10:
					var alpha_f: float = clampf(1.0 - (g_dom - 0.10) / 0.10, 0.0, 1.0)
					var cleaned_g: float = minf(p.g, max_rb + 0.03)
					img.set_pixel(x, y, Color(p.r, cleaned_g, p.b, p.a * alpha_f))
		return

	var bg_col: Color = img.get_pixel(1, 1)
	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue: Array[Vector2i] = []

	for x in range(w):
		_try_enqueue_bg(img, bg_col, x, 0, w, visited, queue)
		_try_enqueue_bg(img, bg_col, x, h - 1, w, visited, queue)
	for y in range(h):
		_try_enqueue_bg(img, bg_col, 0, y, w, visited, queue)
		_try_enqueue_bg(img, bg_col, w - 1, y, w, visited, queue)

	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		img.set_pixel(cur.x, cur.y, Color(0.0, 0.0, 0.0, 0.0))
		if cur.x > 0:
			_try_enqueue_bg(img, bg_col, cur.x - 1, cur.y, w, visited, queue)
		if cur.x + 1 < w:
			_try_enqueue_bg(img, bg_col, cur.x + 1, cur.y, w, visited, queue)
		if cur.y > 0:
			_try_enqueue_bg(img, bg_col, cur.x, cur.y - 1, w, visited, queue)
		if cur.y + 1 < h:
			_try_enqueue_bg(img, bg_col, cur.x, cur.y + 1, w, visited, queue)


func _try_enqueue_bg(
	img: Image,
	bg_col: Color,
	x: int,
	y: int,
	w: int,
	visited: PackedByteArray,
	queue: Array[Vector2i]
) -> void:
	var idx: int = y * w + x
	if visited[idx] != 0:
		return
	var p: Color = img.get_pixel(x, y)
	var dist: float = absf(p.r - bg_col.r) + absf(p.g - bg_col.g) + absf(p.b - bg_col.b)
	var sat: float = maxf(p.r, maxf(p.g, p.b)) - minf(p.r, minf(p.g, p.b))
	if p.a < 0.05 or (dist < 0.34 and sat < 0.14):
		visited[idx] = 1
		queue.append(Vector2i(x, y))
