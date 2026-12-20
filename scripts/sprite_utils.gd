extends RefCounted
class_name SpriteUtils

# Cache các texture đã được tách nền trắng thành trong suốt theo đường dẫn resource
static var _cutout_cache: Dictionary = {}
static var _sheet_frames_cache: Dictionary = {}
static var _multi_row_cache: Dictionary = {}
static var _macedonia_icon_cache: Texture2D = null
static var _honey_icon_cache: Texture2D = null


static func get_honey_amphora_texture(tex_size: int = 96) -> Texture2D:
	if _honey_icon_cache != null:
		return _honey_icon_cache
	if ResourceLoader.exists("res://assets/sprites/binh_mat_ong_hy_lap.png"):
		var loaded: Resource = ResourceLoader.load("res://assets/sprites/binh_mat_ong_hy_lap.png")
		if loaded is Texture2D:
			_honey_icon_cache = get_cutout_texture(loaded as Texture2D, tex_size)
			return _honey_icon_cache

	var sz: int = maxi(48, tex_size)
	var img: Image = Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var cx: float = float(sz) * 0.5
	var terracotta := Color(0.80, 0.44, 0.24, 1.0)
	var dark_clay := Color(0.56, 0.28, 0.14, 1.0)
	var honey := Color(0.99, 0.80, 0.24, 1.0)
	var olive := Color(0.42, 0.72, 0.32, 1.0)

	# Bình amphora Hy Lạp + vòng lá ô-liu & mật ong vàng thanh tỉnh
	for y in range(sz):
		var ny: float = float(y) / float(sz)
		for x in range(sz):
			var nx: float = (float(x) - cx) / float(sz)
			var ax: float = absf(nx)
			# Miệng bình
			if ny >= 0.12 and ny <= 0.21 and ax <= 0.15:
				img.set_pixel(x, y, honey if ny <= 0.16 else terracotta)
			# Cổ bình
			elif ny > 0.21 and ny <= 0.34 and ax <= 0.09:
				img.set_pixel(x, y, terracotta)
			# Quai hai bên cổ bình
			elif ny >= 0.20 and ny <= 0.44 and ax >= 0.16 and ax <= 0.24:
				img.set_pixel(x, y, dark_clay)
			# Thân bầu amphora
			elif ny > 0.34 and ny <= 0.82:
				var body_t: float = (ny - 0.34) / 0.48
				var half_w: float = 0.09 + 0.19 * sin(body_t * PI)
				if ax <= half_w:
					if body_t >= 0.32 and body_t <= 0.58:
						img.set_pixel(x, y, honey)
					elif body_t >= 0.24 and body_t < 0.32:
						img.set_pixel(x, y, olive)
					elif ax >= half_w - 0.03:
						img.set_pixel(x, y, dark_clay)
					else:
						img.set_pixel(x, y, terracotta)
			# Đế bình
			elif ny > 0.82 and ny <= 0.90 and ax <= 0.14:
				img.set_pixel(x, y, dark_clay)

	_honey_icon_cache = ImageTexture.create_from_image(img)
	return _honey_icon_cache


static func get_macedonia_emblem_texture(tex_size: int = 96) -> Texture2D:
	if _macedonia_icon_cache != null:
		return _macedonia_icon_cache
	if ResourceLoader.exists("res://assets/sprites/co_sao_macedonia.png"):
		var loaded: Resource = ResourceLoader.load("res://assets/sprites/co_sao_macedonia.png")
		if loaded is Texture2D:
			_macedonia_icon_cache = get_cutout_texture(loaded as Texture2D, tex_size)
			return _macedonia_icon_cache

	var sz: int = maxi(48, tex_size)
	var img: Image = Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var cx: float = float(sz) * 0.5
	var cy: float = float(sz) * 0.5
	var pad: int = int(round(float(sz) * 0.08))
	var border: int = maxi(2, int(round(float(sz) * 0.05)))
	var blue_bg := Color(0.10, 0.28, 0.62, 1.0)
	var gold := Color(0.98, 0.84, 0.28, 1.0)
	var bright_gold := Color(1.0, 0.94, 0.54, 1.0)

	# Lá cờ xanh hoàng gia viền vàng + Mặt Trời Vergina 16 tia
	for y in range(pad, sz - pad):
		for x in range(pad, sz - pad):
			var on_border: bool = (x < pad + border) or (x >= sz - pad - border) or (y < pad + border) or (y >= sz - pad - border)
			if on_border:
				img.set_pixel(x, y, gold)
				continue
			var dx: float = float(x) + 0.5 - cx
			var dy: float = float(y) + 0.5 - cy
			var dist: float = sqrt(dx * dx + dy * dy)
			var max_r: float = float(sz) * 0.34
			if dist <= max_r * 0.26:
				img.set_pixel(x, y, bright_gold)
			elif dist <= max_r:
				var ang: float = atan2(dy, dx)
				var sector: float = fposmod(ang + PI, TAU / 16.0) / (TAU / 16.0)
				var ray_idx: int = int(floor(fposmod(ang + PI, TAU) / (TAU / 16.0)))
				var ray_limit: float = max_r if (ray_idx % 2 == 0) else (max_r * 0.74)
				var half_w: float = lerpf(0.32, 0.06, clampf(dist / maxf(1.0, ray_limit), 0.0, 1.0))
				if dist <= ray_limit and absf(sector - 0.5) <= half_w:
					img.set_pixel(x, y, gold)
				else:
					img.set_pixel(x, y, blue_bg)
			else:
				img.set_pixel(x, y, blue_bg)

	_macedonia_icon_cache = ImageTexture.create_from_image(img)
	return _macedonia_icon_cache


static func get_cutout_texture(source: Texture2D, max_dim: int = 256) -> Texture2D:
	if source == null:
		return null

	var cache_key: String = "%s_%d" % [source.resource_path, max_dim]
	if source.resource_path != "" and _cutout_cache.has(cache_key):
		return _cutout_cache[cache_key]

	var img: Image = source.get_image()
	if img == null or img.is_empty():
		return source

	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)

	# Kiểm tra 4 góc: hỗ trợ cả nền trắng tinh lẫn nền xám sáng studio (vd #CBCBCB..#FFFFFF)
	var orig_w: int = img.get_width()
	var orig_h: int = img.get_height()
	var c1: Color = img.get_pixel(0, 0)
	var c2: Color = img.get_pixel(orig_w - 1, 0)
	var c3: Color = img.get_pixel(0, orig_h - 1)
	var c4: Color = img.get_pixel(orig_w - 1, orig_h - 1)
	var has_transparent_corners: bool = c1.a < 0.5 or c2.a < 0.5 or c3.a < 0.5 or c4.a < 0.5
	var corners_light: bool = _is_near_white_color(c1) and _is_near_white_color(c2) and _is_near_white_color(c3) and _is_near_white_color(c4)

	if has_transparent_corners or not corners_light:
		if source.resource_path != "":
			_cutout_cache[cache_key] = source
		return source

	var bg_r: int = int(round((c1.r + c2.r + c3.r + c4.r) * 255.0 * 0.25))
	var bg_g: int = int(round((c1.g + c2.g + c3.g + c4.g) * 255.0 * 0.25))
	var bg_b: int = int(round((c1.b + c2.b + c3.b + c4.b) * 255.0 * 0.25))
	var is_gray_studio: bool = mini(bg_r, mini(bg_g, bg_b)) <= 242

	# Thu gọn về độ phân giải gọn (max_dim) để flood-fill nhanh mà vẫn sắc nét trên lưới
	var scale_ratio: float = minf(1.0, float(max_dim) / float(maxi(orig_w, orig_h)))
	var w: int = maxi(1, int(round(orig_w * scale_ratio)))
	var h: int = maxi(1, int(round(orig_h * scale_ratio)))
	if w != orig_w or h != orig_h:
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)

	var data: PackedByteArray = img.get_data()
	var total: int = w * h
	var visited := PackedByteArray()
	visited.resize(total)
	var queue := PackedInt32Array()
	queue.resize(total)
	var q_head: int = 0
	var q_tail: int = 0

	# Đưa toàn bộ pixel viền ngoài thuộc nền trắng/xám sáng vào hàng đợi BFS
	for x in range(w):
		var top_idx: int = x
		if _is_bg_match(data, top_idx, bg_r, bg_g, bg_b):
			visited[top_idx] = 1
			queue[q_tail] = top_idx
			q_tail += 1
		var bot_idx: int = (h - 1) * w + x
		if visited[bot_idx] == 0 and _is_bg_match(data, bot_idx, bg_r, bg_g, bg_b):
			visited[bot_idx] = 1
			queue[q_tail] = bot_idx
			q_tail += 1

	for y in range(1, h - 1):
		var left_idx: int = y * w
		if visited[left_idx] == 0 and _is_bg_match(data, left_idx, bg_r, bg_g, bg_b):
			visited[left_idx] = 1
			queue[q_tail] = left_idx
			q_tail += 1
		var right_idx: int = y * w + (w - 1)
		if visited[right_idx] == 0 and _is_bg_match(data, right_idx, bg_r, bg_g, bg_b):
			visited[right_idx] = 1
			queue[q_tail] = right_idx
			q_tail += 1

	while q_head < q_tail:
		var idx: int = queue[q_head]
		q_head += 1
		data[idx * 4 + 3] = 0

		var px: int = idx % w
		@warning_ignore("integer_division")
		var py: int = idx / w

		if px > 0:
			var n_idx: int = idx - 1
			if visited[n_idx] == 0 and _is_bg_match(data, n_idx, bg_r, bg_g, bg_b):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if px + 1 < w:
			var n_idx: int = idx + 1
			if visited[n_idx] == 0 and _is_bg_match(data, n_idx, bg_r, bg_g, bg_b):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if py > 0:
			var n_idx: int = idx - w
			if visited[n_idx] == 0 and _is_bg_match(data, n_idx, bg_r, bg_g, bg_b):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if py + 1 < h:
			var n_idx: int = idx + w
			if visited[n_idx] == 0 and _is_bg_match(data, n_idx, bg_r, bg_g, bg_b):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1

	# Với ảnh nền xám studio (linh_sparta, ruou_u_dat...), dọn thêm lỗ nền xám khép kín (vd kẽ tay/giáo) nếu khớp chặt màu nền
	if is_gray_studio:
		for idx in range(total):
			if visited[idx] == 1:
				continue
			var b: int = idx * 4
			var r: int = data[b]
			var g: int = data[b + 1]
			var bl: int = data[b + 2]
			var max_c: int = maxi(r, maxi(g, bl))
			var min_c: int = mini(r, mini(g, bl))
			if (max_c - min_c) <= 10 and absi(r - bg_r) <= 12 and absi(g - bg_g) <= 12 and absi(bl - bg_b) <= 12:
				visited[idx] = 1
				data[b + 3] = 0

	# Khử viền sáng/xám 2 lớp sát biên để sprite hòa tự nhiên vào nền Hy Lạp & thẻ UI, không lộ viền thô
	var edge1 := PackedByteArray()
	edge1.resize(total)
	var bg_lum: int = int(round(float(bg_r + bg_g + bg_b) / 3.0))
	for idx in range(total):
		if visited[idx] == 1:
			continue
		var px: int = idx % w
		@warning_ignore("integer_division")
		var py: int = idx / w
		var touches_bg: bool = (
			(px > 0 and visited[idx - 1] == 1)
			or (px + 1 < w and visited[idx + 1] == 1)
			or (py > 0 and visited[idx - w] == 1)
			or (py + 1 < h and visited[idx + w] == 1)
		)
		if touches_bg:
			edge1[idx] = 1
			var b: int = idx * 4
			var r: int = data[b]
			var g: int = data[b + 1]
			var bl: int = data[b + 2]
			var max_c: int = maxi(r, maxi(g, bl))
			var min_c: int = mini(r, mini(g, bl))
			if (max_c - min_c) <= 34 and min_c >= bg_lum - 52:
				var new_a: int = clampi((bg_lum - min_c) * 4, 0, 175)
				data[b + 3] = new_a
				# Giảm nhẹ độ sáng viền để triệt tiêu quầng xám trắng
				data[b] = clampi(int(round(float(r) * 0.84)), 0, 255)
				data[b + 1] = clampi(int(round(float(g) * 0.84)), 0, 255)
				data[b + 2] = clampi(int(round(float(bl) * 0.84)), 0, 255)

	for idx in range(total):
		if visited[idx] == 1 or edge1[idx] == 1:
			continue
		var px: int = idx % w
		@warning_ignore("integer_division")
		var py: int = idx / w
		var near_edge: bool = (
			(px > 0 and edge1[idx - 1] == 1)
			or (px + 1 < w and edge1[idx + 1] == 1)
			or (py > 0 and edge1[idx - w] == 1)
			or (py + 1 < h and edge1[idx + w] == 1)
		)
		if near_edge:
			var b: int = idx * 4
			var r: int = data[b]
			var g: int = data[b + 1]
			var bl: int = data[b + 2]
			var max_c: int = maxi(r, maxi(g, bl))
			var min_c: int = mini(r, mini(g, bl))
			if (max_c - min_c) <= 24 and min_c >= bg_lum - 24:
				data[b + 3] = clampi((bg_lum - min_c) * 6, 40, 215)

	var clean_img: Image = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	# Cắt gọn phần viền trong suốt thừa (giữ đệm 2px) để nhân vật & bẫy không bị thu nhỏ hoặc lệch tâm
	var bounds: Rect2i = _find_opaque_bounds(data, w, 0, 0, w, h)
	if bounds.size.x > 8 and bounds.size.y > 8:
		var pad: int = 2
		var cw: int = bounds.size.x + pad * 2
		var ch: int = bounds.size.y + pad * 2
		var trimmed: Image = Image.create_empty(cw, ch, false, Image.FORMAT_RGBA8)
		trimmed.fill(Color(0.0, 0.0, 0.0, 0.0))
		trimmed.blit_rect(clean_img, bounds, Vector2i(pad, pad))
		clean_img = trimmed

	var tex: ImageTexture = ImageTexture.create_from_image(clean_img)
	if source.resource_path != "":
		_cutout_cache[cache_key] = tex
	return tex


static func apply_cutout_to_sprite(sprite: Sprite2D, target_height: float, max_dim: int = 256) -> void:
	if sprite == null or sprite.texture == null:
		return
	var tex: Texture2D = get_cutout_texture(sprite.texture, max_dim)
	sprite.texture = tex
	var h: float = float(tex.get_height())
	if h > 0.0:
		var s: float = target_height / h
		sprite.scale = Vector2(s, s)


static func extract_sheet_frames(
	source: Texture2D,
	h_frames: int = 4,
	v_frames: int = 1,
	target_cell_height: int = 260
) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	if source == null:
		return result

	var img: Image = source.get_image()
	if img == null or img.is_empty():
		return result

	var orig_w: int = img.get_width()
	var orig_h: int = img.get_height()
	var cols: int = h_frames
	var rows: int = v_frames

	# Nếu cấu hình <= 0 thì tự đoán bố cục 4x1 hoặc 2x2 theo tỷ lệ kích thước ảnh
	if cols <= 0 or rows <= 0:
		var ratio: float = float(orig_w) / maxf(1.0, float(orig_h))
		if ratio >= 1.55:
			cols = 4
			rows = 1
		else:
			cols = 2
			rows = 2

	var cache_key: String = "%s_%dx%d_%d" % [source.resource_path, cols, rows, target_cell_height]
	if source.resource_path != "" and _sheet_frames_cache.has(cache_key):
		return _sheet_frames_cache[cache_key]

	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)

	# Thu gọn hợp lý để tách nền + cắt khung nhanh mà vẫn rất sắc nét trên lưới
	var desired_h: int = maxi(64, target_cell_height * rows)
	var scale_ratio: float = minf(1.0, float(desired_h) / float(orig_h))
	var w: int = maxi(cols, int(round(orig_w * scale_ratio)))
	var h: int = maxi(rows, int(round(orig_h * scale_ratio)))
	if w != orig_w or h != orig_h:
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)

	# Tách nền trắng bên ngoài bằng BFS (giữ nguyên lòng trắng mắt)
	var c1: Color = img.get_pixel(0, 0)
	var c2: Color = img.get_pixel(w - 1, 0)
	var c3: Color = img.get_pixel(0, h - 1)
	var c4: Color = img.get_pixel(w - 1, h - 1)
	var has_transparent_corners: bool = c1.a < 0.5 or c2.a < 0.5 or c3.a < 0.5 or c4.a < 0.5
	var corners_white: bool = _is_near_white_color(c1) and _is_near_white_color(c2) and _is_near_white_color(c3) and _is_near_white_color(c4)
	if not has_transparent_corners and corners_white:
		img = _flood_remove_white_bg(img)

	var data: PackedByteArray = img.get_data()

	# Tìm đường cắt ngang (nếu v_frames > 1 như lưới 2x2) và đường cắt dọc theo khoảng trống an toàn
	var y_cuts: Array[int] = _compute_axis_cuts(data, w, h, rows, true, 0, w)
	var cropped_images: Array[Image] = []
	var max_crop_w: int = 1
	var max_crop_h: int = 1

	for r in range(rows):
		var y0: int = y_cuts[r]
		var y1: int = y_cuts[r + 1]
		var x_cuts: Array[int] = _compute_axis_cuts(data, w, h, cols, false, y0, y1)
		for c in range(cols):
			var x0: int = x_cuts[c]
			var x1: int = x_cuts[c + 1]
			var bounds: Rect2i = _find_opaque_bounds(data, w, x0, y0, x1, y1)
			var crop: Image
			if bounds.size.x > 0 and bounds.size.y > 0:
				crop = img.get_region(bounds)
			else:
				crop = img.get_region(Rect2i(x0, y0, maxi(1, x1 - x0), maxi(1, y1 - y0)))
			cropped_images.append(crop)
			max_crop_w = maxi(max_crop_w, crop.get_width())
			max_crop_h = maxi(max_crop_h, crop.get_height())

	# Chuẩn hóa cả 4 khung về cùng kích thước, căn giữa ngang và căn đáy bàn chân để không bị giật/lệch hàng
	var pad: int = 4
	var canvas_w: int = max_crop_w + pad * 2
	var canvas_h: int = max_crop_h + pad * 2

	for crop in cropped_images:
		var frame_img: Image = Image.create_empty(canvas_w, canvas_h, false, Image.FORMAT_RGBA8)
		frame_img.fill(Color(0.0, 0.0, 0.0, 0.0))
		@warning_ignore("integer_division")
		var dst_x: int = (canvas_w - crop.get_width()) / 2
		var dst_y: int = canvas_h - pad - crop.get_height()
		frame_img.blit_rect(crop, Rect2i(0, 0, crop.get_width(), crop.get_height()), Vector2i(dst_x, dst_y))
		result.append(ImageTexture.create_from_image(frame_img))

	if source.resource_path != "":
		_sheet_frames_cache[cache_key] = result
	return result


static func _flood_remove_white_bg(img: Image) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var c1: Color = img.get_pixel(0, 0)
	var c2: Color = img.get_pixel(w - 1, 0)
	var c3: Color = img.get_pixel(0, h - 1)
	var c4: Color = img.get_pixel(w - 1, h - 1)
	var bg_r: int = int(round((c1.r + c2.r + c3.r + c4.r) * 255.0 * 0.25))
	var bg_g: int = int(round((c1.g + c2.g + c3.g + c4.g) * 255.0 * 0.25))
	var bg_b: int = int(round((c1.b + c2.b + c3.b + c4.b) * 255.0 * 0.25))
	var is_gray_studio: bool = mini(bg_r, mini(bg_g, bg_b)) <= 242

	var data: PackedByteArray = img.get_data()
	var total: int = w * h
	var visited := PackedByteArray()
	visited.resize(total)
	var queue := PackedInt32Array()
	queue.resize(total)
	var q_head: int = 0
	var q_tail: int = 0

	for x in range(w):
		var top_idx: int = x
		if _is_bg_match(data, top_idx, bg_r, bg_g, bg_b):
			visited[top_idx] = 1
			queue[q_tail] = top_idx
			q_tail += 1
		var bot_idx: int = (h - 1) * w + x
		if visited[bot_idx] == 0 and _is_bg_match(data, bot_idx, bg_r, bg_g, bg_b):
			visited[bot_idx] = 1
			queue[q_tail] = bot_idx
			q_tail += 1

	for y in range(1, h - 1):
		var left_idx: int = y * w
		if visited[left_idx] == 0 and _is_bg_match(data, left_idx, bg_r, bg_g, bg_b):
			visited[left_idx] = 1
			queue[q_tail] = left_idx
			q_tail += 1
		var right_idx: int = y * w + (w - 1)
		if visited[right_idx] == 0 and _is_bg_match(data, right_idx, bg_r, bg_g, bg_b):
			visited[right_idx] = 1
			queue[q_tail] = right_idx
			q_tail += 1

	while q_head < q_tail:
		var idx: int = queue[q_head]
		q_head += 1
		data[idx * 4 + 3] = 0

		var px: int = idx % w
		@warning_ignore("integer_division")
		var py: int = idx / w

		if px > 0:
			var n_idx: int = idx - 1
			if visited[n_idx] == 0 and _is_bg_match(data, n_idx, bg_r, bg_g, bg_b):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if px + 1 < w:
			var n_idx: int = idx + 1
			if visited[n_idx] == 0 and _is_bg_match(data, n_idx, bg_r, bg_g, bg_b):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if py > 0:
			var n_idx: int = idx - w
			if visited[n_idx] == 0 and _is_bg_match(data, n_idx, bg_r, bg_g, bg_b):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if py + 1 < h:
			var n_idx: int = idx + w
			if visited[n_idx] == 0 and _is_bg_match(data, n_idx, bg_r, bg_g, bg_b):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1

	if is_gray_studio:
		for idx in range(total):
			if visited[idx] == 1:
				continue
			var b: int = idx * 4
			var r: int = data[b]
			var g: int = data[b + 1]
			var bl: int = data[b + 2]
			var max_c: int = maxi(r, maxi(g, bl))
			var min_c: int = mini(r, mini(g, bl))
			if (max_c - min_c) <= 10 and absi(r - bg_r) <= 12 and absi(g - bg_g) <= 12 and absi(bl - bg_b) <= 12:
				visited[idx] = 1
				data[b + 3] = 0

	var bg_lum: int = int(round(float(bg_r + bg_g + bg_b) / 3.0))
	for idx in range(total):
		if visited[idx] == 1:
			continue
		var px: int = idx % w
		@warning_ignore("integer_division")
		var py: int = idx / w
		var touches_bg: bool = (
			(px > 0 and visited[idx - 1] == 1)
			or (px + 1 < w and visited[idx + 1] == 1)
			or (py > 0 and visited[idx - w] == 1)
			or (py + 1 < h and visited[idx + w] == 1)
		)
		if touches_bg:
			var b: int = idx * 4
			var r: int = data[b]
			var g: int = data[b + 1]
			var bl: int = data[b + 2]
			var max_c: int = maxi(r, maxi(g, bl))
			var min_c: int = mini(r, mini(g, bl))
			if (max_c - min_c) <= 32 and min_c >= bg_lum - 46:
				data[b + 3] = clampi((bg_lum - min_c) * 4, 0, 185)
				data[b] = clampi(int(round(float(r) * 0.86)), 0, 255)
				data[b + 1] = clampi(int(round(float(g) * 0.86)), 0, 255)
				data[b + 2] = clampi(int(round(float(bl) * 0.86)), 0, 255)

	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)


static func _compute_axis_cuts(
	data: PackedByteArray,
	img_w: int,
	img_h: int,
	segments: int,
	is_vertical_axis: bool,
	cross_start: int,
	cross_end: int
) -> Array[int]:
	var axis_len: int = img_h if is_vertical_axis else img_w
	var cuts: Array[int] = [0]
	if segments <= 1:
		cuts.append(axis_len)
		return cuts

	var cell_len: float = float(axis_len) / float(segments)
	var search_radius: int = maxi(4, int(round(cell_len * 0.16)))

	for i in range(1, segments):
		var nominal: int = int(round(cell_len * float(i)))
		var min_pos: int = maxi(cuts[i - 1] + 8, nominal - search_radius)
		var max_pos: int = mini(axis_len - 8, nominal + search_radius)

		# Ưu tiên cắt chính giữa khoảng trống trong suốt gần vị trí chia đều nhất để không cắt lẹm chi tiết tay/mũ
		var best_pos: int = nominal
		var best_score: int = 1000000000
		var empty_run_start: int = -1
		var best_empty_center: int = -1
		var best_empty_dist: int = 1000000000

		for pos in range(min_pos, max_pos + 1):
			var opaque_count: int = _count_opaque_line(data, img_w, pos, is_vertical_axis, cross_start, cross_end)
			if opaque_count == 0:
				if empty_run_start == -1:
					empty_run_start = pos
			else:
				if empty_run_start != -1:
					@warning_ignore("integer_division")
					var run_center: int = (empty_run_start + pos - 1) / 2
					var dist: int = absi(run_center - nominal)
					if dist < best_empty_dist:
						best_empty_dist = dist
						best_empty_center = run_center
					empty_run_start = -1

			var score: int = opaque_count * 100 + absi(pos - nominal)
			if score < best_score:
				best_score = score
				best_pos = pos

		if empty_run_start != -1:
			@warning_ignore("integer_division")
			var run_center: int = (empty_run_start + max_pos) / 2
			var dist: int = absi(run_center - nominal)
			if dist < best_empty_dist:
				best_empty_dist = dist
				best_empty_center = run_center

		if best_empty_center != -1:
			cuts.append(best_empty_center)
		else:
			cuts.append(best_pos)

	cuts.append(axis_len)
	return cuts


static func _count_opaque_line(
	data: PackedByteArray,
	img_w: int,
	pos: int,
	is_vertical_axis: bool,
	cross_start: int,
	cross_end: int
) -> int:
	var count: int = 0
	if is_vertical_axis:
		var row_offset: int = pos * img_w
		for x in range(cross_start, cross_end):
			if data[(row_offset + x) * 4 + 3] > 24:
				count += 1
	else:
		for y in range(cross_start, cross_end):
			if data[(y * img_w + pos) * 4 + 3] > 24:
				count += 1
	return count


static func _find_opaque_bounds(
	data: PackedByteArray,
	img_w: int,
	x0: int,
	y0: int,
	x1: int,
	y1: int
) -> Rect2i:
	var min_x: int = x1
	var min_y: int = y1
	var max_x: int = x0 - 1
	var max_y: int = y0 - 1

	for y in range(y0, y1):
		var row_offset: int = y * img_w
		for x in range(x0, x1):
			if data[(row_offset + x) * 4 + 3] > 24:
				if x < min_x:
					min_x = x
				if x > max_x:
					max_x = x
				if y < min_y:
					min_y = y
				if y > max_y:
					max_y = y

	if max_x < min_x or max_y < min_y:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func extract_multi_row_animations(
	source: Texture2D,
	row_names: Array[String],
	target_row_height: int = 210
) -> Dictionary:
	var result: Dictionary = {}
	if source == null or row_names.is_empty():
		return result

	var rows: int = row_names.size()
	var cache_key: String = "%s_rows%d_%d" % [source.resource_path, rows, target_row_height]
	if source.resource_path != "" and _multi_row_cache.has(cache_key):
		return _multi_row_cache[cache_key]

	var img: Image = source.get_image()
	if img == null or img.is_empty():
		return result
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)

	var orig_w: int = img.get_width()
	var orig_h: int = img.get_height()
	var desired_h: int = maxi(128, target_row_height * rows)
	var scale_ratio: float = minf(1.0, float(desired_h) / float(orig_h))
	var w: int = maxi(rows * 8, int(round(orig_w * scale_ratio)))
	var h: int = maxi(rows * 8, int(round(orig_h * scale_ratio)))
	if w != orig_w or h != orig_h:
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)

	var c1: Color = img.get_pixel(0, 0)
	var c2: Color = img.get_pixel(w - 1, 0)
	var c3: Color = img.get_pixel(0, h - 1)
	var c4: Color = img.get_pixel(w - 1, h - 1)
	var has_transparent_corners: bool = c1.a < 0.5 or c2.a < 0.5 or c3.a < 0.5 or c4.a < 0.5
	var corners_light: bool = _is_near_white_color(c1) and _is_near_white_color(c2) and _is_near_white_color(c3) and _is_near_white_color(c4)
	if not has_transparent_corners and corners_light:
		img = _flood_remove_white_bg(img)

	var data: PackedByteArray = img.get_data()
	var y_cuts: Array[int] = _compute_axis_cuts(data, w, h, rows, true, 0, w)

	var row_crops: Array = []
	var max_crop_w: int = 1
	var max_crop_h: int = 1
	var min_seg_w: int = maxi(36, int(round(float(w) * 0.042)))
	# Dùng merge_gap rất nhỏ (~4px) để chỉ nối bụi/tia rời thuộc cùng 1 nhân vật, KHÔNG bao giờ gộp 2-3 khung liền nhau thành 1 cụm
	var merge_gap: int = maxi(2, int(round(float(w) * 0.003)))

	for r in range(rows):
		var y0: int = y_cuts[r]
		var y1: int = y_cuts[r + 1]
		var row_h: int = maxi(32, y1 - y0)
		var segments: Array[Vector2i] = _detect_row_segments(data, w, y0, y1, min_seg_w, merge_gap)
		segments = _split_merged_segments(data, w, y0, y1, segments, row_h, min_seg_w)
		var crops_for_row: Array[Image] = []
		for seg in segments:
			var bounds: Rect2i = _find_opaque_bounds(data, w, seg.x, y0, seg.y, y1)
			if bounds.size.x >= min_seg_w and bounds.size.y >= 16:
				var crop: Image = img.get_region(bounds)
				crops_for_row.append(crop)
				max_crop_w = maxi(max_crop_w, crop.get_width())
				max_crop_h = maxi(max_crop_h, crop.get_height())
		row_crops.append(crops_for_row)

	var pad: int = 4
	var canvas_w: int = max_crop_w + pad * 2
	var canvas_h: int = max_crop_h + pad * 2

	for r in range(rows):
		var anim_name: String = row_names[r]
		var tex_list: Array[Texture2D] = []
		var crops_for_row: Array = row_crops[r]
		for crop_item in crops_for_row:
			var crop: Image = crop_item as Image
			var frame_img: Image = Image.create_empty(canvas_w, canvas_h, false, Image.FORMAT_RGBA8)
			frame_img.fill(Color(0.0, 0.0, 0.0, 0.0))
			@warning_ignore("integer_division")
			var dst_x: int = (canvas_w - crop.get_width()) / 2
			var dst_y: int = canvas_h - pad - crop.get_height()
			frame_img.blit_rect(crop, Rect2i(0, 0, crop.get_width(), crop.get_height()), Vector2i(dst_x, dst_y))
			tex_list.append(ImageTexture.create_from_image(frame_img))
		result[anim_name] = tex_list

	if source.resource_path != "":
		_multi_row_cache[cache_key] = result
	return result


static func _split_merged_segments(
	data: PackedByteArray,
	img_w: int,
	y0: int,
	y1: int,
	segments: Array[Vector2i],
	row_h: int,
	min_seg_w: int
) -> Array[Vector2i]:
	if segments.is_empty():
		return segments

	# Ước lượng bề rộng chuẩn của 1 khung đơn từ các đoạn bình thường trong hàng (hoặc tỷ lệ chiều cao hàng)
	var normal_widths: Array[int] = []
	var max_reasonable_single: int = int(round(float(row_h) * 1.45))
	for seg in segments:
		var sw: int = seg.y - seg.x
		if sw >= min_seg_w and sw <= max_reasonable_single:
			normal_widths.append(sw)
	normal_widths.sort()

	var ref_w: int = int(round(float(row_h) * 1.05))
	if not normal_widths.is_empty():
		@warning_ignore("integer_division")
		ref_w = normal_widths[normal_widths.size() / 2]
	ref_w = maxi(min_seg_w + 16, ref_w)

	var output: Array[Vector2i] = []
	for seg in segments:
		var sw: int = seg.y - seg.x
		if sw <= int(round(float(ref_w) * 1.52)):
			output.append(seg)
			continue

		# Đoạn quá rộng (do 2-3 khung chạm bụi chân hoặc vũ khí sát nhau): tách tại thung lũng ít pixel đục nhất
		var parts: int = maxi(2, int(round(float(sw) / float(ref_w))))
		var sub_cuts: Array[int] = [seg.x]
		var step: float = float(sw) / float(parts)
		var search_r: int = maxi(6, int(round(step * 0.24)))
		for p in range(1, parts):
			var nominal: int = seg.x + int(round(step * float(p)))
			var lo: int = maxi(sub_cuts[p - 1] + min_seg_w, nominal - search_r)
			var hi: int = mini(seg.y - min_seg_w, nominal + search_r)
			if lo >= hi:
				sub_cuts.append(nominal)
				continue
			var best_x: int = nominal
			var best_score: int = 1000000000
			for x in range(lo, hi + 1):
				var opq: int = _count_opaque_line(data, img_w, x, false, y0, y1)
				var sc: int = opq * 120 + absi(x - nominal)
				if sc < best_score:
					best_score = sc
					best_x = x
			sub_cuts.append(best_x)
		sub_cuts.append(seg.y)

		for i in range(sub_cuts.size() - 1):
			var a: int = sub_cuts[i]
			var b: int = sub_cuts[i + 1]
			if (b - a) >= min_seg_w:
				output.append(Vector2i(a, b))

	return output


static func _detect_row_segments(
	data: PackedByteArray,
	img_w: int,
	y0: int,
	y1: int,
	min_seg_w: int,
	merge_gap: int
) -> Array[Vector2i]:
	var raw_segs: Array[Vector2i] = []
	var in_seg: bool = false
	var seg_start: int = 0
	for x in range(img_w):
		var has_px: bool = _count_opaque_line(data, img_w, x, false, y0, y1) > 1
		if has_px and not in_seg:
			in_seg = true
			seg_start = x
		elif not has_px and in_seg:
			in_seg = false
			raw_segs.append(Vector2i(seg_start, x))
	if in_seg:
		raw_segs.append(Vector2i(seg_start, img_w))

	var merged: Array[Vector2i] = []
	for seg in raw_segs:
		if not merged.is_empty() and (seg.x - merged[merged.size() - 1].y) <= merge_gap:
			var last: Vector2i = merged[merged.size() - 1]
			merged[merged.size() - 1] = Vector2i(last.x, seg.y)
		else:
			merged.append(seg)

	var filtered: Array[Vector2i] = []
	for seg in merged:
		if (seg.y - seg.x) >= min_seg_w:
			filtered.append(seg)
	return filtered


static func _is_near_white_color(c: Color) -> bool:
	var max_c: float = maxf(c.r, maxf(c.g, c.b))
	var min_c: float = minf(c.r, minf(c.g, c.b))
	return c.a > 0.9 and min_c >= 0.74 and (max_c - min_c) <= 0.12


static func _is_bg_white(data: PackedByteArray, idx: int) -> bool:
	var b: int = idx * 4
	var r: int = data[b]
	var g: int = data[b + 1]
	var bl: int = data[b + 2]
	var max_c: int = maxi(r, maxi(g, bl))
	var min_c: int = mini(r, mini(g, bl))
	return min_c >= 190 and (max_c - min_c) <= 28


static func _is_bg_match(data: PackedByteArray, idx: int, bg_r: int, bg_g: int, bg_b: int) -> bool:
	var b: int = idx * 4
	var r: int = data[b]
	var g: int = data[b + 1]
	var bl: int = data[b + 2]
	var max_c: int = maxi(r, maxi(g, bl))
	var min_c: int = mini(r, mini(g, bl))
	if (max_c - min_c) > 28:
		return false
	if min_c >= 210:
		return true
	return min_c >= 184 and absi(r - bg_r) <= 28 and absi(g - bg_g) <= 28 and absi(bl - bg_b) <= 28
