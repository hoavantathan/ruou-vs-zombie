extends RefCounted
class_name SpriteUtils

# Cache các texture đã được tách nền trắng thành trong suốt theo đường dẫn resource
static var _cutout_cache: Dictionary = {}
static var _sheet_frames_cache: Dictionary = {}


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

	# Nếu ảnh gốc đã có nền trong suốt ở các góc thì giữ nguyên
	var orig_w: int = img.get_width()
	var orig_h: int = img.get_height()
	var c1: Color = img.get_pixel(0, 0)
	var c2: Color = img.get_pixel(orig_w - 1, 0)
	var c3: Color = img.get_pixel(0, orig_h - 1)
	var c4: Color = img.get_pixel(orig_w - 1, orig_h - 1)
	var has_transparent_corners: bool = c1.a < 0.5 or c2.a < 0.5 or c3.a < 0.5 or c4.a < 0.5
	var corners_white: bool = _is_near_white_color(c1) and _is_near_white_color(c2) and _is_near_white_color(c3) and _is_near_white_color(c4)

	if has_transparent_corners or not corners_white:
		if source.resource_path != "":
			_cutout_cache[cache_key] = source
		return source

	# Thu gọn về độ phân giải gọn (256px) để flood-fill nhanh (~10ms) mà vẫn sắc nét trên lưới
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

	# Đưa tất cả pixel viền ngoài màu trắng vào hàng đợi BFS (không ảnh hưởng phần mắt trắng bên trong)
	for x in range(w):
		var top_idx: int = x
		if _is_bg_white(data, top_idx):
			visited[top_idx] = 1
			queue[q_tail] = top_idx
			q_tail += 1
		var bot_idx: int = (h - 1) * w + x
		if visited[bot_idx] == 0 and _is_bg_white(data, bot_idx):
			visited[bot_idx] = 1
			queue[q_tail] = bot_idx
			q_tail += 1

	for y in range(1, h - 1):
		var left_idx: int = y * w
		if visited[left_idx] == 0 and _is_bg_white(data, left_idx):
			visited[left_idx] = 1
			queue[q_tail] = left_idx
			q_tail += 1
		var right_idx: int = y * w + (w - 1)
		if visited[right_idx] == 0 and _is_bg_white(data, right_idx):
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
			if visited[n_idx] == 0 and _is_bg_white(data, n_idx):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if px + 1 < w:
			var n_idx: int = idx + 1
			if visited[n_idx] == 0 and _is_bg_white(data, n_idx):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if py > 0:
			var n_idx: int = idx - w
			if visited[n_idx] == 0 and _is_bg_white(data, n_idx):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if py + 1 < h:
			var n_idx: int = idx + w
			if visited[n_idx] == 0 and _is_bg_white(data, n_idx):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1

	# Làm mềm nhẹ viền 1px sát vùng đã xóa để tránh viền răng cưa trắng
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
			var min_c: int = mini(r, mini(g, bl))
			if min_c >= 195:
				data[b + 3] = int(clampi((255 - min_c) * 4, 0, 255))

	var clean_img: Image = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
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
		if _is_bg_white(data, top_idx):
			visited[top_idx] = 1
			queue[q_tail] = top_idx
			q_tail += 1
		var bot_idx: int = (h - 1) * w + x
		if visited[bot_idx] == 0 and _is_bg_white(data, bot_idx):
			visited[bot_idx] = 1
			queue[q_tail] = bot_idx
			q_tail += 1

	for y in range(1, h - 1):
		var left_idx: int = y * w
		if visited[left_idx] == 0 and _is_bg_white(data, left_idx):
			visited[left_idx] = 1
			queue[q_tail] = left_idx
			q_tail += 1
		var right_idx: int = y * w + (w - 1)
		if visited[right_idx] == 0 and _is_bg_white(data, right_idx):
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
			if visited[n_idx] == 0 and _is_bg_white(data, n_idx):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if px + 1 < w:
			var n_idx: int = idx + 1
			if visited[n_idx] == 0 and _is_bg_white(data, n_idx):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if py > 0:
			var n_idx: int = idx - w
			if visited[n_idx] == 0 and _is_bg_white(data, n_idx):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1
		if py + 1 < h:
			var n_idx: int = idx + w
			if visited[n_idx] == 0 and _is_bg_white(data, n_idx):
				visited[n_idx] = 1
				queue[q_tail] = n_idx
				q_tail += 1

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
			var min_c: int = mini(r, mini(g, bl))
			if min_c >= 195:
				data[b + 3] = int(clampi((255 - min_c) * 4, 0, 255))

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


static func _is_near_white_color(c: Color) -> bool:
	return c.a > 0.9 and c.r >= 0.9 and c.g >= 0.9 and c.b >= 0.9


static func _is_bg_white(data: PackedByteArray, idx: int) -> bool:
	var b: int = idx * 4
	var r: int = data[b]
	var g: int = data[b + 1]
	var bl: int = data[b + 2]
	var max_c: int = maxi(r, maxi(g, bl))
	var min_c: int = mini(r, mini(g, bl))
	return min_c >= 224 and (max_c - min_c) <= 26
