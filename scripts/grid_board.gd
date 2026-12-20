extends Node2D
class_name GridBoard

signal cell_clicked(col: int, row: int)
signal cancel_requested

const COLS: int = 9
const ROWS: int = 5
# Giá trị mặc định Chương 1 (giữ hằng số tương thích ngược với các script cũ)
const CELL_SIZE: Vector2 = Vector2(79.0, 89.0)
const GRID_ORIGIN: Vector2 = Vector2(320.0, 152.0)
const CART_X: float = 232.0
const HOUSE_BREACH_X: float = 155.0

const COLOR_GRID_SUBTLE: Color = Color(1.0, 0.95, 0.78, 0.28)
const COLOR_HOVER_VALID: Color = Color(0.98, 0.88, 0.35, 0.34)
const COLOR_HOVER_INVALID: Color = Color(0.92, 0.25, 0.22, 0.36)
const COLOR_LOCKED_MASK: Color = Color(0.08, 0.06, 0.04, 0.30)

# Tọa độ lưới và xe chốt hàng thích ứng theo từng chương (không đè lên cột 0)
var grid_origin: Vector2 = GRID_ORIGIN
var cell_size: Vector2 = CELL_SIZE
var cart_x_per_row: Array[float] = [232.0, 232.0, 232.0, 232.0, 232.0]
var house_breach_x_per_row: Array[float] = [155.0, 155.0, 155.0, 155.0, 155.0]
var river_cols: Array[int] = []
var selected_unit_preview_id: String = ""

var occupied_cells: Dictionary = {}
var hovered_cell: Vector2i = Vector2i(-1, -1)
var has_unit_selected: bool = false
var can_afford_selected: bool = false
var is_fusion_mode: bool = false
var fusion_target_cells: Array[Vector2i] = []
var is_shovel_mode: bool = false

# Hỗ trợ màn hướng dẫn: giới hạn ô được phép đặt & vòng sáng nhấp nháy chỉ dẫn
var restricted_cell: Vector2i = Vector2i(-1, -1)
var highlight_cell: Vector2i = Vector2i(-1, -1)
var _pulse_time: float = 0.0


func _ready() -> void:
	queue_redraw()


func configure_for_chapter(chapter_num: int) -> void:
	if chapter_num == 2:
		# Căn khớp sân lát đá 5x9 trên assets/sprites/bg_chuong_2.png (1280x720)
		# Xe chốt hàng nằm hẳn trên hành lang đá cẩm thạch bên trái theo phối cảnh, không lấn vào cột 0
		grid_origin = Vector2(296.0, 200.0)
		cell_size = Vector2(77.5, 80.5)
		cart_x_per_row = [234.0, 216.0, 198.0, 180.0, 162.0]
		house_breach_x_per_row = [158.0, 142.0, 126.0, 110.0, 94.0]
	else:
		# Chương 1: sân đình assets/sprites/bg_chuong_1.png
		grid_origin = GRID_ORIGIN
		cell_size = CELL_SIZE
		cart_x_per_row = [232.0, 232.0, 232.0, 232.0, 232.0]
		house_breach_x_per_row = [155.0, 155.0, 155.0, 155.0, 155.0]
	river_cols = []
	queue_redraw()


func set_river_cols(cols: Array) -> void:
	river_cols = []
	for c in cols:
		var ci: int = int(c)
		if ci >= 0 and ci < COLS and not river_cols.has(ci):
			river_cols.append(ci)
	river_cols.sort()
	queue_redraw()


func is_river_cell(col: int, _row: int = 0) -> bool:
	return river_cols.has(col)


func can_place_unit_on_cell(unit_id: String, col: int, row: int) -> bool:
	if not is_cell_allowed(col, row):
		return false
	if is_river_cell(col, row):
		# Trên mặt nước sông (Cột 6 & 7): chỉ cho đặt bẫy chìm Rượu Ủ Đất, không đặt bình thường!
		return unit_id == "ruou_u_dat"
	return true


func get_river_world_x_bounds() -> Vector2:
	if river_cols.is_empty():
		return Vector2(-1.0, -1.0)
	var min_c: int = river_cols[0]
	var max_c: int = river_cols[river_cols.size() - 1]
	return Vector2(
		grid_origin.x + float(min_c) * cell_size.x,
		grid_origin.x + float(max_c + 1) * cell_size.x
	)


func get_cart_pos(row: int) -> Vector2:
	var r: int = clampi(row, 0, ROWS - 1)
	var cx: float = cart_x_per_row[r] if r < cart_x_per_row.size() else CART_X
	return Vector2(cx, get_row_center_y(r))


func get_house_breach_x(row: int) -> float:
	var r: int = clampi(row, 0, ROWS - 1)
	return house_breach_x_per_row[r] if r < house_breach_x_per_row.size() else HOUSE_BREACH_X


func world_x_to_col(world_x: float) -> int:
	return clampi(int(floor((world_x - grid_origin.x) / maxf(1.0, cell_size.x))), 0, COLS - 1)


func _process(delta: float) -> void:
	var needs_redraw: bool = false
	var mouse_pos: Vector2 = get_local_mouse_position()
	var new_hover: Vector2i = screen_to_cell(mouse_pos)
	if new_hover != hovered_cell:
		hovered_cell = new_hover
		needs_redraw = true

	if is_valid_cell(highlight_cell.x, highlight_cell.y) or is_shovel_mode:
		_pulse_time += delta * 5.0
		needs_redraw = true

	if needs_redraw:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		cancel_requested.emit()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_requested.emit()
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			var cell: Vector2i = screen_to_cell(get_local_mouse_position())
			if is_valid_cell(cell.x, cell.y):
				cell_clicked.emit(cell.x, cell.y)
				get_viewport().set_input_as_handled()


func set_selection_preview(
	selected: bool,
	affordable: bool,
	fusion_mode: bool = false,
	valid_fusion_cells: Array[Vector2i] = [],
	shovel_mode: bool = false,
	selected_id: String = ""
) -> void:
	has_unit_selected = selected
	can_afford_selected = affordable
	is_fusion_mode = fusion_mode
	fusion_target_cells.assign(valid_fusion_cells)
	is_shovel_mode = shovel_mode
	selected_unit_preview_id = selected_id
	queue_redraw()


func set_tutorial_cell_guide(target_cell: Vector2i, restrict_to_target: bool) -> void:
	highlight_cell = target_cell
	restricted_cell = target_cell if restrict_to_target else Vector2i(-1, -1)
	_pulse_time = 0.0
	queue_redraw()


func clear_tutorial_cell_guide() -> void:
	highlight_cell = Vector2i(-1, -1)
	restricted_cell = Vector2i(-1, -1)
	queue_redraw()


func is_cell_allowed(col: int, row: int) -> bool:
	if not is_valid_cell(col, row):
		return false
	if is_valid_cell(restricted_cell.x, restricted_cell.y):
		return col == restricted_cell.x and row == restricted_cell.y
	return true


func is_valid_cell(col: int, row: int) -> bool:
	return col >= 0 and col < COLS and row >= 0 and row < ROWS


func is_cell_occupied(col: int, row: int) -> bool:
	var key := Vector2i(col, row)
	if not occupied_cells.has(key):
		return false
	var unit: Node = occupied_cells[key]
	if not is_instance_valid(unit):
		occupied_cells.erase(key)
		return false
	return true


func get_unit_at(col: int, row: int) -> Node:
	var key := Vector2i(col, row)
	if not occupied_cells.has(key):
		return null
	var unit: Node = occupied_cells[key]
	if not is_instance_valid(unit):
		occupied_cells.erase(key)
		return null
	return unit


func register_unit(col: int, row: int, unit: Node) -> void:
	occupied_cells[Vector2i(col, row)] = unit
	queue_redraw()


func unregister_unit(col: int, row: int) -> void:
	var key := Vector2i(col, row)
	if occupied_cells.has(key):
		occupied_cells.erase(key)
		queue_redraw()


func screen_to_cell(pos: Vector2) -> Vector2i:
	var rel: Vector2 = pos - grid_origin
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	var col: int = int(floor(rel.x / cell_size.x))
	var row: int = int(floor(rel.y / cell_size.y))
	if not is_valid_cell(col, row):
		return Vector2i(-1, -1)
	return Vector2i(col, row)


func cell_to_center(col: int, row: int) -> Vector2:
	return grid_origin + Vector2(
		(float(col) + 0.5) * cell_size.x,
		(float(row) + 0.5) * cell_size.y
	)


func get_row_center_y(row: int) -> float:
	return grid_origin.y + (float(row) + 0.5) * cell_size.y


func get_grid_rect() -> Rect2:
	return Rect2(grid_origin, Vector2(COLS * cell_size.x, ROWS * cell_size.y))


func _draw() -> void:
	var show_grid_lines: bool = has_unit_selected or is_shovel_mode or is_valid_cell(highlight_cell.x, highlight_cell.y)

	# Khi đang chọn unit hoặc đang có ô chỉ dẫn tutorial, vẽ khung lưới mảnh để dễ căn ô trên nền tranh
	if show_grid_lines:
		for row in range(ROWS):
			for col in range(COLS):
				var tile_pos := grid_origin + Vector2(col * cell_size.x, row * cell_size.y)
				var tile_rect := Rect2(tile_pos, cell_size)
				if is_valid_cell(restricted_cell.x, restricted_cell.y) and (col != restricted_cell.x or row != restricted_cell.y):
					draw_rect(tile_rect, COLOR_LOCKED_MASK, true)
				elif is_river_cell(col, row):
					var river_fill: Color = Color(0.24, 0.72, 0.96, 0.22) if selected_unit_preview_id == "ruou_u_dat" else Color(0.10, 0.34, 0.56, 0.28)
					draw_rect(tile_rect, river_fill, true)
				draw_rect(tile_rect, COLOR_GRID_SUBTLE, false, 1.2)
		# Vẽ vạch gợi ý mép bờ sông (Cột 5 = index 4) khi bản đồ có sông
		if not river_cols.is_empty():
			var bank_col: int = river_cols[0] - 1
			if bank_col >= 0:
				var bx: float = grid_origin.x + float(bank_col + 1) * cell_size.x
				draw_line(
					Vector2(bx, grid_origin.y),
					Vector2(bx, grid_origin.y + float(ROWS) * cell_size.y),
					Color(0.54, 0.88, 1.0, 0.65),
					2.4,
					true
				)

	# Vẽ vòng sáng nhấp nháy + mũi tên chỉ vào ô gợi ý của Tutorial
	if is_valid_cell(highlight_cell.x, highlight_cell.y):
		var pulse: float = 0.5 + 0.5 * sin(_pulse_time)
		var cell_pos := grid_origin + Vector2(
			highlight_cell.x * cell_size.x,
			highlight_cell.y * cell_size.y
		)
		var cell_rect := Rect2(cell_pos + Vector2(2.0, 2.0), cell_size - Vector2(4.0, 4.0))
		var center: Vector2 = cell_to_center(highlight_cell.x, highlight_cell.y)

		draw_rect(cell_rect, Color(1.0, 0.88, 0.28, 0.16 + 0.24 * pulse), true)
		draw_rect(cell_rect, Color(1.0, 0.94, 0.42, 0.72 + 0.28 * pulse), false, 3.5)
		draw_arc(center, 24.0 + pulse * 8.0, 0.0, TAU, 36, Color(1.0, 0.96, 0.52, 0.9), 3.0)

		# Mũi tên vàng nảy nhẹ phía trên ô gợi ý
		var arrow_bob: float = sin(_pulse_time * 1.2) * 6.0
		var tip := Vector2(center.x, cell_pos.y - 6.0 + arrow_bob)
		var arrow_pts := PackedVector2Array([
			tip,
			tip + Vector2(-14.0, -16.0),
			tip + Vector2(-6.0, -16.0),
			tip + Vector2(-6.0, -34.0),
			tip + Vector2(6.0, -34.0),
			tip + Vector2(6.0, -16.0),
			tip + Vector2(14.0, -16.0),
		])
		draw_colored_polygon(arrow_pts, Color(1.0, 0.88, 0.22, 0.98))
		draw_polyline(
			PackedVector2Array([
				arrow_pts[0], arrow_pts[1], arrow_pts[2], arrow_pts[3],
				arrow_pts[4], arrow_pts[5], arrow_pts[6], arrow_pts[0]
			]),
			Color(0.42, 0.22, 0.04, 1.0),
			2.0
		)

	# Tô sáng các ô Rượu Sơ Khai hợp lệ khi đang chọn thẻ Phối Hương Liệu (Gừng Ấm / Quế Hồi)
	if is_fusion_mode:
		for f_cell in fusion_target_cells:
			var f_pos := grid_origin + Vector2(f_cell.x * cell_size.x, f_cell.y * cell_size.y)
			var f_rect := Rect2(f_pos + Vector2(3.0, 3.0), cell_size - Vector2(6.0, 6.0))
			draw_rect(f_rect, Color(0.98, 0.78, 0.25, 0.24), true)
			draw_rect(f_rect, Color(1.0, 0.88, 0.35, 0.92), false, 3.0)

	# Tô sáng nhấp nháy đỏ-vàng các ô đang có đơn vị khi bật chế độ Xẻng
	if is_shovel_mode:
		var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 1.15)
		for row in range(ROWS):
			for col in range(COLS):
				if not is_cell_occupied(col, row):
					continue
				var cell_pos := grid_origin + Vector2(col * cell_size.x, row * cell_size.y)
				var cell_rect := Rect2(cell_pos + Vector2(3.0, 3.0), cell_size - Vector2(6.0, 6.0))
				var is_hovered: bool = hovered_cell.x == col and hovered_cell.y == row
				if is_hovered:
					draw_rect(cell_rect, Color(0.95, 0.28, 0.18, 0.36), true)
					draw_rect(cell_rect, Color(1.0, 0.45, 0.24, 1.0), false, 3.5)
				else:
					draw_rect(cell_rect, Color(0.95, 0.55, 0.20, 0.12 + 0.14 * pulse), true)
					draw_rect(cell_rect, Color(1.0, 0.68, 0.26, 0.65 + 0.35 * pulse), false, 2.5)

	# Highlight ô đang trỏ chuột khi người chơi đã chọn unit
	if has_unit_selected and is_valid_cell(hovered_cell.x, hovered_cell.y):
		var hover_pos := grid_origin + Vector2(
			hovered_cell.x * cell_size.x,
			hovered_cell.y * cell_size.y
		)
		var hover_rect := Rect2(hover_pos + Vector2(2.0, 2.0), cell_size - Vector2(4.0, 4.0))
		var valid_place: bool
		if is_fusion_mode:
			valid_place = can_afford_selected and fusion_target_cells.has(hovered_cell)
		else:
			valid_place = (
				can_afford_selected
				and can_place_unit_on_cell(selected_unit_preview_id, hovered_cell.x, hovered_cell.y)
				and not is_cell_occupied(hovered_cell.x, hovered_cell.y)
			)
		var fill_color: Color = COLOR_HOVER_VALID if valid_place else COLOR_HOVER_INVALID
		var border_color: Color = Color(1.0, 0.93, 0.45, 0.95) if valid_place else Color(1.0, 0.35, 0.3, 0.95)
		draw_rect(hover_rect, fill_color, true)
		draw_rect(hover_rect, border_color, false, 3.0)
