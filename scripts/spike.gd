class_name Spike
extends Area2D
## Obstáculo: espinhos machucam o jogador enquanto ele encostar.


func _physics_process(_delta: float) -> void:
	for area in get_overlapping_areas():
		var p := area.get_parent()
		if p != null and p.has_method("take_damage"):
			p.call("take_damage", 1, global_position.x)
