class_name Gem
extends Area2D
## Item colecionável (cena instanciada várias vezes pelo level). Dá pontos.

const SHEET := preload("res://assets/sprites/gemas.png")

@export var value := 100

var collected := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var sfx: AudioStreamPlayer = $Sfx


func _ready() -> void:
	var row := randi() % 4  # cor aleatória
	var seq: Array = []
	for i in 4:
		seq.append(row * 4 + i)
	sprite.sprite_frames = SpriteUtil.build_frames(SHEET, Vector2i(16, 16), {
		"spin": {"frames": seq, "fps": 6.0},
	})
	sprite.play("spin")
	sprite.frame = randi() % 4
	body_entered.connect(_on_body_entered)
	var tw := create_tween().set_loops()
	tw.tween_property(sprite, "position:y", -3.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sprite, "position:y", 3.0, 0.6).set_trans(Tween.TRANS_SINE)


func _on_body_entered(body: Node2D) -> void:
	if collected or not (body is Player):
		return
	collected = true
	Game.add_score(value)
	sfx.play()
	set_deferred("monitoring", false)
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2(1.8, 1.8), 0.2)
	tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.2)
	tw.tween_interval(0.15)
	tw.tween_callback(queue_free)
