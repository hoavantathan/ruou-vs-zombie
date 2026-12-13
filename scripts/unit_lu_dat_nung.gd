extends UnitBase

@onready var ladder_visual: Node2D = $LadderVisual


func _ready() -> void:
	super._ready()
	add_to_group("lu_dat_nung")
	if ladder_visual != null:
		ladder_visual.visible = false


func take_damage(amount: int, source_type: String = "melee") -> void:
	super.take_damage(amount, source_type)
	if is_dead or sprite == null:
		return
	var ratio: float = float(current_hp) / float(max_hp)
	if ratio <= 0.33:
		sprite.modulate = Color(0.72, 0.56, 0.52, 1.0)
	elif ratio <= 0.66:
		sprite.modulate = Color(0.86, 0.76, 0.72, 1.0)
