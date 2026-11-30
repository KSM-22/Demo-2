class_name Diddy
extends Node2D
## P. Diddy: aparece quando o jogador entra na sala. Morre com UM pisão na cabeça.

signal appeared
signal was_defeated

const SHEET := preload("res://assets/sprites/personagens.png")

var active := false
var is_defeated := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hurtbox: Area2D = $Hurtbox
@onready var sfx_hee: AudioStreamPlayer = $SfxHee


func _ready() -> void:
	sprite.sprite_frames = SpriteUtil.build_frames(SHEET, Vector2i(32, 32), {
		"idle": {"frames": [16], "fps": 1.0},
	})
	sprite.play("idle")
	sprite.flip_h = true  # olha para a esquerda (de onde o jogador vem)
	visible = false
	hurtbox.monitorable = false


func appear() -> void:
	if active or is_defeated:
		return
	active = true
	visible = true
	modulate.a = 0.0
	scale = Vector2(1.0, 0.2)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	if is_defeated:
		return
	hurtbox.monitorable = true
	appeared.emit()
	var bob := create_tween().set_loops()
	bob.tween_property(sprite, "position:y", -16.0, 0.35)
	bob.tween_property(sprite, "position:y", -14.0, 0.35)


func say_dialogue(text: String) -> void:
	visible = true
	hurtbox.monitorable = false
	var bubble := Label.new()
	bubble.text = text
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.size = Vector2(180, 52)
	bubble.position = Vector2(-90, -86)
	bubble.add_theme_font_size_override("font_size", 12)
	bubble.add_theme_color_override("font_color", Color.BLACK)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.95)
	style.set_corner_radius_all(6)
	style.set_border_width_all(2)
	style.border_color = Color.BLACK
	style.set_content_margin_all(6)
	bubble.add_theme_stylebox_override("normal", style)
	bubble.modulate.a = 0.0
	add_child(bubble)
	var tw := create_tween()
	tw.tween_property(bubble, "modulate:a", 1.0, 0.3)
	await get_tree().create_timer(3.2).timeout


# Chamado pelo jogador quando pisa na cabeça.
func stomped() -> void:
	if is_defeated or not active:
		return
	is_defeated = true
	hurtbox.set_deferred("monitorable", false)
	sfx_hee.play()  # hee hee!
	Game.add_score(1000)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.4, 0.1), 0.25)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): visible = false)
	was_defeated.emit()
