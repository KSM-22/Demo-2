class_name Fifty
extends Node2D
## 50 Cent: agradece quando a luz acende.

signal thanks_finished

const SHEET := preload("res://assets/sprites/personagens.png")

var bubble: Label

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	sprite.sprite_frames = SpriteUtil.build_frames(SHEET, Vector2i(32, 32), {
		"idle": {"frames": [15], "fps": 1.0},
	})
	sprite.play("idle")
	bubble = Label.new()
	bubble.text = "Valeu por me salvar,\nFat Shady!"
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble.size = Vector2(150, 40)
	bubble.position = Vector2(-75, -82)
	bubble.add_theme_font_size_override("font_size", 12)
	bubble.add_theme_color_override("font_color", Color.BLACK)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.95)
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(2)
	sb.border_color = Color.BLACK
	bubble.add_theme_stylebox_override("normal", sb)
	bubble.modulate.a = 0.0
	add_child(bubble)


func thank() -> void:
	var tw := create_tween()
	tw.tween_property(bubble, "modulate:a", 1.0, 0.3)
	await get_tree().create_timer(3.2).timeout
	thanks_finished.emit()
