extends UnitBase

# Bẫy Bình Rượu Ủ Đất (Chương 2 - Hy Lạp Cổ Đại):
# - Chôn ngầm dưới ô đất (sẵn sàng kích hoạt sau 0.6s).
# - Khi zombie bước vào ô (đặc biệt là Zombie Cưỡi Voi hạng nặng):
#   + Nổ tung bẫy đất trong bán kính 115 px:
#     * Gây 620 sát thương cực lớn + choáng 2.8s + phá đội hình lên mục tiêu hạng nặng (Voi Chiến / Boss)!
#     * Gây 240 sát thương + choáng 1.8s + phá đội hình lên zombie thường xung quanh!
#   + Giải phóng ô lưới ngay sau khi nổ để người chơi tiếp tục đặt đơn vị mới.
@export var arm_delay: float = 0.6
@export var trigger_distance: float = 46.0
@export var blast_radius: float = 115.0
@export var base_blast_damage: int = 240
@export var heavy_blast_damage: int = 560

var _arm_timer: float = 0.6
var _is_armed: bool = false
var _detonated: bool = false
var _pulse: float = 0.0
var _rain_exposure: float = 0.0
var _rain_diluted: bool = false


func _ready() -> void:
	super._ready()
	# Không tham gia chặn đường như tường bình thường — để zombie bước hẳn lên bẫy rồi nổ!
	remove_from_group("units")
	add_to_group("trap_units")
	_arm_timer = arm_delay
	_is_armed = false
	if sprite != null:
		sprite.modulate = Color(0.86, 0.80, 0.72, 0.85)
	queue_redraw()


func _process(delta: float) -> void:
	if is_dead or _detonated:
		return

	_pulse += delta * 5.0
	if not _is_armed:
		_arm_timer -= delta
		if _arm_timer <= 0.0:
			_is_armed = true
			if sprite != null:
				sprite.modulate = Color(1.05, 0.96, 0.82, 1.0)
	else:
		var env: Node = get_tree().get_first_node_in_group("env_controller")
		if env != null and env.get("is_raining") == true:
			_rain_exposure += delta
			if _rain_exposure >= 16.0 and not _rain_diluted:
				_rain_diluted = true
				if sprite != null:
					sprite.modulate = Color(0.76, 0.88, 1.0, 0.92)
		_check_trigger()

	queue_redraw()


func _check_trigger() -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		if int(z.get("row")) != row:
			continue
		var z2d: Node2D = z as Node2D
		if z2d == null:
			continue
		if absf(z2d.global_position.x - global_position.x) <= trigger_distance:
			_detonate()
			return


func _detonate() -> void:
	if _detonated or is_dead:
		return
	_detonated = true
	is_dead = true
	monitoring = false
	monitorable = false

	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		var z2d: Node2D = z as Node2D
		if z2d == null:
			continue
		if global_position.distance_to(z2d.global_position) <= blast_radius:
			var heavy: bool = z.get("is_heavy") == true
			var raw_dmg: int = heavy_blast_damage if heavy else base_blast_damage
			# Nếu bẫy ngâm mưa giông quá lâu không kích hoạt kịp, nước mưa làm loãng nhẹ 20% lực nổ
			var dmg: int = int(round(float(raw_dmg) * (0.80 if _rain_diluted else 1.0)))
			if z.has_method("apply_elephant_armor_break"):
				z.apply_elephant_armor_break()
			if z.has_method("apply_formation_break"):
				z.apply_formation_break(4.5)
			if z.has_method("apply_trap_stun"):
				z.apply_trap_stun(3.0 if heavy else 1.8)
			elif z.has_method("apply_stun"):
				z.apply_stun(2.2)
			if z.has_method("take_damage"):
				z.take_damage(dmg, "trap")

	_spawn_blast_fx()
	died.emit(col, row)
	queue_free()


func _spawn_blast_fx() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var fx := Node2D.new()
	fx.global_position = global_position
	fx.z_index = 5
	parent_node.add_child(fx)

	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(12):
		var ang: float = (TAU / 12.0) * float(i)
		pts.append(Vector2(cos(ang) * 44.0, sin(ang) * 28.0))
	ring.polygon = pts
	ring.color = Color(0.98, 0.58, 0.16, 0.85)
	fx.add_child(ring)

	var shards_colors := [
		Color(0.76, 0.36, 0.16, 0.96),
		Color(0.98, 0.74, 0.22, 0.96),
		Color(0.46, 0.28, 0.14, 0.94),
	]
	for i in range(10):
		var sh := Polygon2D.new()
		sh.color = shards_colors[i % shards_colors.size()]
		sh.polygon = PackedVector2Array([Vector2(-6, -4), Vector2(6, -5), Vector2(7, 4), Vector2(-5, 5)])
		fx.add_child(sh)
		var ang: float = (TAU / 10.0) * float(i) + randf_range(-0.2, 0.2)
		var dist: float = randf_range(38.0, 92.0)
		var dest := Vector2(cos(ang) * dist, sin(ang) * dist * 0.75 - 18.0)
		var stw: Tween = fx.create_tween()
		stw.set_parallel(true)
		stw.tween_property(sh, "position", dest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		stw.tween_property(sh, "rotation", randf_range(-4.0, 4.0), 0.42)
		stw.tween_property(sh, "modulate:a", 0.0, 0.35).set_delay(0.10)

	var tw: Tween = fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(2.4, 2.4), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.38)
	tw.chain().tween_callback(fx.queue_free)


func _draw() -> void:
	if is_dead:
		return
	var p: float = 0.5 + 0.5 * sin(_pulse)
	var col_ring: Color = Color(0.98, 0.64, 0.20, 0.42 + 0.28 * p) if _is_armed else Color(0.68, 0.56, 0.40, 0.30)
	var pts := PackedVector2Array()
	for i in range(17):
		var ang: float = (TAU / 16.0) * float(i)
		pts.append(Vector2(cos(ang) * 32.0, 18.0 + sin(ang) * 14.0))
	draw_polyline(pts, col_ring, 2.2, true)
