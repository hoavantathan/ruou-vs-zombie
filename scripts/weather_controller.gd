extends Node2D
class_name WeatherController

signal weather_state_changed(state_id: String, badge_key: String)

# Quản lý thời tiết, chu kỳ ngày/đêm, sương mù, sấm chớp, đuốc đêm và hiệu ứng mặt nước sông cho Chương 2.
# Tham gia nhóm "env_controller" để Zombie, Bẫy, Hào Rượu và Cung Thủ truy vấn nhanh O(1).

var current_state: String = "day" # "day", "river_day", "night_moon", "rain_storm", "night_fog", "dusk_storm", "night_tempest"
var is_night: bool = false
var is_raining: bool = false
var is_foggy: bool = false
var is_stealth_swim: bool = false
var river_x_min: float = -1.0
var river_x_max: float = -1.0
var river_y_min: float = 200.0
var river_y_max: float = 602.5

var _canvas_modulate: CanvasModulate = null
var _rain_particles: CPUParticles2D = null
var _wind_particles: CPUParticles2D = null
var _fx_layer: Node2D = null
var _modulate_tween: Tween = null

var _time: float = 0.0
var _lightning_timer: float = 7.5
var _lightning_flash: float = 0.0
var _target_modulate: Color = Color.WHITE


func _ready() -> void:
	add_to_group("env_controller")
	z_index = 8

	_canvas_modulate = CanvasModulate.new()
	_canvas_modulate.name = "EnvModulate"
	_canvas_modulate.color = Color.WHITE
	add_child(_canvas_modulate)

	_rain_particles = CPUParticles2D.new()
	_rain_particles.name = "RainParticles"
	_rain_particles.position = Vector2(700.0, -20.0)
	_rain_particles.amount = 150
	_rain_particles.lifetime = 0.95
	_rain_particles.preprocess = 0.8
	_rain_particles.emitting = false
	_rain_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain_particles.emission_rect_extents = Vector2(760.0, 20.0)
	_rain_particles.direction = Vector2(-0.36, 1.0)
	_rain_particles.spread = 4.0
	_rain_particles.gravity = Vector2(-140.0, 620.0)
	_rain_particles.initial_velocity_min = 480.0
	_rain_particles.initial_velocity_max = 660.0
	_rain_particles.scale_amount_min = 1.6
	_rain_particles.scale_amount_max = 2.8
	_rain_particles.color = Color(0.76, 0.88, 1.0, 0.56)
	_rain_particles.z_index = 9
	add_child(_rain_particles)

	_wind_particles = CPUParticles2D.new()
	_wind_particles.name = "WindMistParticles"
	_wind_particles.position = Vector2(1320.0, 380.0)
	_wind_particles.amount = 42
	_wind_particles.lifetime = 4.2
	_wind_particles.preprocess = 2.5
	_wind_particles.emitting = false
	_wind_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_wind_particles.emission_rect_extents = Vector2(40.0, 260.0)
	_wind_particles.direction = Vector2(-1.0, 0.08)
	_wind_particles.spread = 10.0
	_wind_particles.gravity = Vector2(-24.0, 0.0)
	_wind_particles.initial_velocity_min = 110.0
	_wind_particles.initial_velocity_max = 190.0
	_wind_particles.scale_amount_min = 6.0
	_wind_particles.scale_amount_max = 14.0
	_wind_particles.color = Color(0.74, 0.82, 0.92, 0.22)
	_wind_particles.z_index = 9
	add_child(_wind_particles)


func configure_river_bounds(x_min: float, x_max: float, y_min: float, y_max: float) -> void:
	river_x_min = x_min
	river_x_max = x_max
	river_y_min = y_min
	river_y_max = y_max
	queue_redraw()


func clear_river() -> void:
	river_x_min = -1.0
	river_x_max = -1.0
	queue_redraw()


func has_river() -> bool:
	return river_x_min >= 0.0 and river_x_max > river_x_min


func is_x_in_river(world_x: float) -> bool:
	return has_river() and world_x >= river_x_min and world_x <= river_x_max


func get_river_speed_multiplier() -> float:
	if not has_river():
		return 1.0
	# Màn 6 đêm trăng: quân Ba Tư bơi ngầm vượt sông nhanh hơn so với ban ngày (0.70 thay vì 0.58)
	return 0.70 if is_stealth_swim else 0.58


func get_night_attack_speed_multiplier() -> float:
	# Ban đêm: Zombie Cuồng Loạn và Chiến Binh Ba Tư tăng 15% tốc độ đánh (chu kỳ đánh giảm còn 85%)
	return 0.85 if is_night else 1.0


func get_archer_range_multiplier() -> float:
	# Mưa giông mặt đất trơn trượt: giảm 20% tầm bắn của Zombie Cung Thủ
	return 0.80 if is_raining else 1.0


func get_puddle_decay_rate() -> float:
	# Nước mưa làm loãng Hào Rượu nhanh hơn 25%
	return 1.25 if is_raining else 1.0


func apply_weather(state_id: String, smooth_seconds: float = 0.0, stealth_swim: bool = false) -> void:
	current_state = state_id
	is_stealth_swim = stealth_swim

	var target_col: Color = Color.WHITE
	var rain_on: bool = false
	var rain_amount: int = 150
	var wind_on: bool = false
	var badge_key: String = ""

	match state_id:
		"river_day":
			is_night = false
			is_raining = false
			is_foggy = false
			target_col = Color(1.0, 1.0, 1.0, 1.0)
			badge_key = "ch2.weather.river_day"
		"night_moon":
			is_night = true
			is_raining = false
			is_foggy = false
			target_col = Color(0.76, 0.83, 0.99, 1.0)
			badge_key = "ch2.weather.night_moon"
		"rain_storm":
			is_night = false
			is_raining = true
			is_foggy = false
			rain_on = true
			rain_amount = 165
			target_col = Color(0.76, 0.83, 0.93, 1.0)
			badge_key = "ch2.weather.rain_storm"
		"night_fog":
			is_night = true
			is_raining = false
			is_foggy = true
			wind_on = true
			target_col = Color(0.70, 0.78, 0.94, 1.0)
			badge_key = "ch2.weather.night_fog"
		"dusk_storm":
			is_night = false
			is_raining = true
			is_foggy = false
			rain_on = true
			rain_amount = 150
			target_col = Color(0.84, 0.74, 0.78, 1.0)
			badge_key = "ch2.weather.dusk_storm"
		"night_tempest":
			is_night = true
			is_raining = true
			is_foggy = true
			rain_on = true
			rain_amount = 210
			wind_on = true
			target_col = Color(0.64, 0.71, 0.92, 1.0)
			badge_key = "ch2.weather.night_tempest"
		_:
			is_night = false
			is_raining = false
			is_foggy = false
			target_col = Color.WHITE
			badge_key = "ch2.weather.day_clear"

	_target_modulate = target_col
	if _rain_particles != null:
		_rain_particles.amount = rain_amount
		_rain_particles.emitting = rain_on
	if _wind_particles != null:
		_wind_particles.emitting = wind_on

	if _canvas_modulate != null:
		if _modulate_tween != null and _modulate_tween.is_valid():
			_modulate_tween.kill()
		if smooth_seconds > 0.05:
			_modulate_tween = create_tween()
			_modulate_tween.tween_property(_canvas_modulate, "color", target_col, smooth_seconds)
		else:
			_canvas_modulate.color = target_col

	_lightning_timer = randf_range(5.5, 9.5)
	queue_redraw()
	weather_state_changed.emit(state_id, badge_key)


func _process(delta: float) -> void:
	_time += delta
	var needs_redraw: bool = false

	if is_raining:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(6.5, 12.5) if current_state == "night_tempest" else randf_range(8.5, 15.0)
			_lightning_flash = 0.72
		if _lightning_flash > 0.0:
			_lightning_flash = maxf(0.0, _lightning_flash - delta * 3.4)
			needs_redraw = true

	if is_night or is_foggy or has_river():
		needs_redraw = true

	if needs_redraw:
		queue_redraw()


func _draw() -> void:
	# 1. Dòng chảy ánh sáng nhẹ dọc mặt sông (Cột 6 & 7) để dễ nhận biết vùng nước
	if has_river():
		var river_w: float = river_x_max - river_x_min
		for i in range(7):
			var phase: float = fposmod(_time * 44.0 + float(i) * 58.0, river_y_max - river_y_min)
			var ry: float = river_y_min + phase
			var rx: float = river_x_min + 18.0 + float((i * 37) % int(maxf(20.0, river_w - 36.0)))
			var alpha: float = 0.24 * sin((phase / maxf(1.0, river_y_max - river_y_min)) * PI)
			draw_line(Vector2(rx, ry), Vector2(rx + 18.0, ry + 6.0), Color(0.76, 0.95, 1.0, alpha), 2.0, true)

	# 2. Ánh đuốc bập bùng bên tường thành Hy Lạp & ánh trăng xanh vào Ban Đêm
	if is_night:
		var flicker: float = 0.85 + 0.15 * sin(_time * 11.5) + 0.08 * sin(_time * 23.0)
		var torch_positions := [
			Vector2(175.0, 245.0),
			Vector2(105.0, 325.0),
			Vector2(150.0, 390.0),
		]
		for tp in torch_positions:
			draw_circle(tp, 58.0 * flicker, Color(1.0, 0.62, 0.18, 0.13))
			draw_circle(tp, 28.0 * flicker, Color(1.0, 0.82, 0.36, 0.18))

	# 3. Làn sương mù dày đặc trôi từ mép phải ở Màn 8 (và bão tối Màn 9)
	if is_foggy:
		var fog_alpha_base: float = 0.34 if current_state == "night_fog" else 0.20
		# Phủ màn sương mờ phía bên phải nơi zombie bất ngờ lao ra
		draw_rect(Rect2(Vector2(820.0, 84.0), Vector2(460.0, 636.0)), Color(0.70, 0.78, 0.88, fog_alpha_base * 0.52), true)
		draw_rect(Rect2(Vector2(980.0, 84.0), Vector2(300.0, 636.0)), Color(0.74, 0.82, 0.90, fog_alpha_base * 0.70), true)
		for i in range(6):
			var drift: float = fposmod(_time * (28.0 + float(i) * 7.0) + float(i) * 210.0, 1480.0)
			var fx: float = 1380.0 - drift
			var fy: float = 175.0 + float(i) * 86.0 + sin(_time * 0.8 + float(i)) * 12.0
			draw_circle(Vector2(fx, fy), 120.0 + float(i % 3) * 35.0, Color(0.78, 0.85, 0.92, fog_alpha_base * 0.28))

	# 4. Chớp sáng sấm sét khi mưa giông
	if _lightning_flash > 0.01:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)), Color(0.92, 0.96, 1.0, _lightning_flash * 0.34), true)
