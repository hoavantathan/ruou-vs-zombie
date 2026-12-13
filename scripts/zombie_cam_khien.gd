extends ZombieCoDai

# Zombie Cầm Khiên: khi khiên còn nguyên chỉ nhận ~45% sát thương đạn thường; bị khắc chế bởi Rượu Gừng / Quế Hồi / Hào Rượu
@export var max_shield_hp: int = 180
@export var normal_damage_ratio: float = 0.45

var shield_hp: int = 180

@onready var shield_bar: ProgressBar = $ShieldBar


func _ready() -> void:
	super._ready()
	shield_hp = max_shield_hp
	_update_shield_bar()


func take_damage(amount: int, damage_type: String = "normal") -> void:
	if is_dead:
		return

	var final_dmg: int = amount
	if shield_hp > 0:
		var bypass_shield: bool = (
			damage_type == "fire"
			or damage_type == "spice"
			or damage_type == "explosive"
			or is_drunk()
		)
		if bypass_shield:
			# Hiệu ứng nhiệt/lửa/men mạnh xuyên khiên và bào mòn khiên nhanh
			shield_hp = max(0, shield_hp - amount)
		else:
			# Đạn bắn thẳng thông thường bị khiên đỡ 55% (chỉ nhận ~45% sát thương)
			shield_hp = max(0, shield_hp - int(round(float(amount) * 0.65)))
			final_dmg = maxi(1, int(round(float(amount) * normal_damage_ratio)))
			_play_shield_clang_flash()
		_update_shield_bar()

	super.take_damage(final_dmg, damage_type)


func crush_by_cart() -> void:
	shield_hp = 0
	if shield_bar != null:
		shield_bar.visible = false
	super.crush_by_cart()


func _die_normal() -> void:
	shield_hp = 0
	if shield_bar != null:
		shield_bar.visible = false
	super._die_normal()


func _update_shield_bar() -> void:
	if shield_bar == null:
		return
	shield_bar.max_value = maxi(1, max_shield_hp)
	shield_bar.value = maxi(0, shield_hp)
	shield_bar.visible = shield_hp > 0 and shield_hp < max_shield_hp


func _play_shield_clang_flash() -> void:
	if animated_sprite == null:
		return
	_cancel_hit_tween()
	animated_sprite.modulate = Color(1.25, 1.25, 1.38, 1.0)
	_hit_tween = create_tween()
	_hit_tween.tween_property(animated_sprite, "modulate", _get_effective_tint(), 0.12)
