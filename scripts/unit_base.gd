extends Area2D
class_name UnitBase

signal died(col: int, row: int)

@export var max_hp: int = 100
@export var cost: int = 50
@export var cooldown_time: float = 5.0
@export var display_name: String = "Unit"
@export var sprite_target_height: float = 82.0

var current_hp: int = 100
var col: int = 0
var row: int = 0
var is_dead: bool = false
var has_ladder: bool = false

var _idle_time: float = 0.0
var _dynamic_ladder: Node2D = null

@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var hp_bar: ProgressBar = $HpBar


func _ready() -> void:
	add_to_group("units")
	current_hp = max_hp
	SpriteUtils.apply_cutout_to_sprite(sprite, sprite_target_height)
	_idle_time = randf_range(0.0, TAU)
	_update_hp_bar()


func _process(delta: float) -> void:
	if is_dead:
		return
	_idle_time += delta * 2.6
	visual.position.y = sin(_idle_time) * 1.6


func setup_cell(grid_col: int, grid_row: int, world_pos: Vector2) -> void:
	col = grid_col
	row = grid_row
	global_position = world_pos


func take_damage(amount: int, source_type: String = "melee") -> void:
	if is_dead:
		return
	var final_dmg: int = amount
	# Nếu nằm trong Màn Sương Trần Men, giảm 60% sát thương đá ném / tên tầm xa
	if (source_type == "boulder" or source_type == "arrow") and _is_protected_by_tran_men():
		final_dmg = maxi(1, int(round(float(amount) * 0.4)))
	# Nếu nằm trong Hào Quang Cờ Sao Macedonia (3x3), tăng kỷ luật giảm 30% mọi sát thương nhận vào
	if _is_bolstered_by_macedonia():
		final_dmg = maxi(1, int(round(float(final_dmg) * 0.7)))
	current_hp = max(0, current_hp - final_dmg)
	_update_hp_bar()
	_play_hit_flash()
	if current_hp <= 0:
		is_dead = true
		died.emit(col, row)
		queue_free()


func _is_protected_by_tran_men() -> bool:
	var mists: Array[Node] = get_tree().get_nodes_in_group("tran_men_units")
	for m in mists:
		if not is_instance_valid(m) or m.is_dead:
			continue
		if absi(m.col - col) <= 1 and absi(m.row - row) <= 1:
			return true
	return false


func _is_bolstered_by_macedonia() -> bool:
	var standards: Array[Node] = get_tree().get_nodes_in_group("macedonia_units")
	for s in standards:
		if not is_instance_valid(s) or s.is_dead:
			continue
		if s.has_method("is_aura_active") and not s.is_aura_active():
			continue
		if absi(s.col - col) <= 1 and absi(s.row - row) <= 1:
			return true
	return false


func attach_ladder(ladder_tex: Texture2D = null) -> void:
	if has_ladder or is_dead:
		return
	has_ladder = true
	var existing_ladder: Node2D = get_node_or_null("LadderVisual") as Node2D
	if ladder_tex != null:
		if existing_ladder != null:
			existing_ladder.visible = false
		if _dynamic_ladder != null and is_instance_valid(_dynamic_ladder):
			_dynamic_ladder.queue_free()
		_dynamic_ladder = _create_sprite_ladder_visual(ladder_tex)
		add_child(_dynamic_ladder)
		return
	if existing_ladder != null:
		existing_ladder.visible = true
		existing_ladder.scale = Vector2(1.25, 0.8)
		var tw: Tween = create_tween()
		tw.tween_property(existing_ladder, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	if _dynamic_ladder == null:
		_dynamic_ladder = _create_dynamic_ladder_visual()
		add_child(_dynamic_ladder)


func _create_sprite_ladder_visual(ladder_tex: Texture2D) -> Node2D:
	var root := Node2D.new()
	root.z_index = 2
	var ladder_sprite := Sprite2D.new()
	ladder_sprite.texture = ladder_tex
	var target_h: float = 136.0
	var tex_h: float = float(ladder_tex.get_height())
	var s: float = target_h / tex_h if tex_h > 0.0 else 0.14
	ladder_sprite.scale = Vector2(s, s)
	ladder_sprite.position = Vector2(22.0, 38.0 - target_h * 0.5)
	root.add_child(ladder_sprite)

	root.scale = Vector2(1.12, 0.88)
	var tw: Tween = create_tween()
	tw.tween_property(root, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return root


func _create_dynamic_ladder_visual() -> Node2D:
	var root := Node2D.new()
	root.position = Vector2(16.0, 2.0)
	var rail_l := Polygon2D.new()
	rail_l.color = Color(0.48, 0.28, 0.12, 1.0)
	rail_l.polygon = PackedVector2Array([Vector2(-6, -32), Vector2(-1, -32), Vector2(12, 28), Vector2(7, 28)])
	root.add_child(rail_l)
	var rail_r := Polygon2D.new()
	rail_r.color = Color(0.56, 0.34, 0.15, 1.0)
	rail_r.polygon = PackedVector2Array([Vector2(8, -32), Vector2(13, -32), Vector2(26, 28), Vector2(21, 28)])
	root.add_child(rail_r)
	for ry in [-22.0, -8.0, 6.0, 18.0]:
		var rung := Polygon2D.new()
		rung.color = Color(0.7, 0.46, 0.22, 1.0)
		var shift: float = (ry + 32.0) * 0.21
		rung.polygon = PackedVector2Array([
			Vector2(-4 + shift, ry), Vector2(12 + shift, ry),
			Vector2(13 + shift, ry + 5), Vector2(-3 + shift, ry + 5)
		])
		root.add_child(rung)
	return root


func heal(amount: int) -> void:
	if is_dead or current_hp >= max_hp:
		return
	current_hp = mini(max_hp, current_hp + amount)
	_update_hp_bar()
	if visual != null:
		visual.modulate = Color(0.85, 1.35, 0.85, 1.0)
		var tween: Tween = create_tween()
		tween.tween_property(visual, "modulate", Color.WHITE, 0.22)


func _update_hp_bar() -> void:
	if hp_bar == null or max_hp <= 0:
		return
	hp_bar.max_value = max_hp
	hp_bar.value = current_hp
	hp_bar.visible = current_hp < max_hp


func _play_hit_flash() -> void:
	if visual == null:
		return
	visual.modulate = Color(1.45, 0.72, 0.72, 1.0)
	var tween: Tween = create_tween()
	tween.tween_property(visual, "modulate", Color.WHITE, 0.14)
