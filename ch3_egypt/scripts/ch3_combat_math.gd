extends RefCounted
class_name Ch3CombatMath

# Công thức tầm bắn đạn vòng cung (arc/lob) & quỹ đạo parabol cho toàn bộ Chương 3 (Màn 1-9).
# Hỗ trợ giảm tầm theo mê cung (stage_maze_mult), thời tiết (wind/sandstorm weather_mult)
# và phong ấn Obelisk của Boss Imhotep (boss_seal_mult).

const MIN_EFFECTIVE_RANGE: float = 96.0


static func get_effective_range(
	base_range: float,
	stage_cfg: Dictionary,
	active_weather: Dictionary,
	boss_seal_mult: float = 1.0,
	unit_cfg: Dictionary = {}
) -> float:
	var maze_mult: float = clampf(float(stage_cfg.get("stage_maze_mult", 1.0)), 0.4, 1.2)
	var is_maze: bool = maze_mult < 0.99 or stage_cfg.get("maze_preset", null) != null
	var lob_bonus_px: float = 0.0
	if is_maze and not unit_cfg.is_empty():
		var maze_bonus_mult: float = clampf(float(unit_cfg.get("maze_range_bonus_mult", 1.0)), 1.0, 1.35)
		maze_mult = minf(1.0, maze_mult * maze_bonus_mult)
		lob_bonus_px = maxf(0.0, float(unit_cfg.get("maze_lob_over_wall_bonus_px", 0.0)))
	var weather_mult: float = clampf(float(active_weather.get("weather_mult", 1.0)), 0.4, 1.2)
	var seal_mult: float = clampf(boss_seal_mult, 0.35, 1.0)
	var effective: float = base_range * maze_mult * weather_mult * seal_mult + lob_bonus_px * weather_mult * seal_mult
	return maxf(MIN_EFFECTIVE_RANGE, effective)


static func get_range_multiplier(
	stage_cfg: Dictionary,
	active_weather: Dictionary,
	boss_seal_mult: float = 1.0
) -> float:
	var maze_mult: float = clampf(float(stage_cfg.get("stage_maze_mult", 1.0)), 0.4, 1.2)
	var weather_mult: float = clampf(float(active_weather.get("weather_mult", 1.0)), 0.4, 1.2)
	var seal_mult: float = clampf(boss_seal_mult, 0.35, 1.0)
	return maze_mult * weather_mult * seal_mult


static func get_range_ring_color(range_mult: float, seal_active: bool = false) -> Color:
	# Cảnh báo/đổi màu vòng tầm rơi trên mặt đất khi bị giảm tầm bởi mê cung, bão cát hoặc phong ấn Obelisk
	if seal_active or range_mult <= 0.62:
		return Color(0.96, 0.32, 0.58, 0.90) # Đỏ tím cảnh báo phong ấn / giảm tầm nặng
	if range_mult <= 0.82:
		return Color(1.0, 0.64, 0.24, 0.86) # Cam cảnh báo mê cung / bão cát
	if range_mult < 0.98:
		return Color(1.0, 0.86, 0.34, 0.82) # Vàng cảnh báo gió nhẹ
	return Color(0.42, 0.94, 0.62, 0.78) # Xanh ngọc tầm chuẩn đầy đủ


static func compute_arc_point(start_pos: Vector2, target_pos: Vector2, t: float, arc_height: float) -> Vector2:
	var clamped_t: float = clampf(t, 0.0, 1.0)
	var linear: Vector2 = start_pos.lerp(target_pos, clamped_t)
	var lift: float = 4.0 * arc_height * clamped_t * (1.0 - clamped_t)
	return Vector2(linear.x, linear.y - lift)
