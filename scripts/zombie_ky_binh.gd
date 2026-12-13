extends ZombieCoDai

# Zombie Kỵ Binh: phi ngựa nhanh (~31 px/giây); khi đi qua Hào Rượu bị trượt ngã/giảm tốc cực mạnh và loạng choạng
@export var drunk_cavalry_speed_mult: float = 0.32
@export var drunk_stagger_duration: float = 2.8


func apply_hao_ruou(_speed_mult: float, dmg_mult: float, duration: float) -> void:
	# Ngựa trượt mạnh trên Hào Rượu -> giảm tốc sâu xuống ~32% và loạng choạng lâu hơn
	super.apply_hao_ruou(drunk_cavalry_speed_mult, dmg_mult, maxf(duration, drunk_stagger_duration))


func _update_walk_state(delta: float) -> void:
	var prev_tilt: float = walk_tilt_degrees
	if is_drunk():
		walk_tilt_degrees = 10.5
	super._update_walk_state(delta)
	walk_tilt_degrees = prev_tilt
