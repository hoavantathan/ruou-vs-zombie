extends ZombieCoDai

# Zombie Vác Gỗ: máu cao, đi chậm, húc phá Lu Đất Nung gây sát thương gấp 3 lần zombie thường (60 thay vì 20)
@export var wall_damage_multiplier: float = 3.0


func _compute_attack_damage(unit: Area2D) -> int:
	var base_dmg: float = float(attack_damage)
	if unit != null and unit.is_in_group("lu_dat_nung"):
		base_dmg *= wall_damage_multiplier
	return maxi(1, int(round(base_dmg * _hao_ruou_dmg_mult)))
