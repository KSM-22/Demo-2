class_name Bat
extends CharacterBody2D
## Inimigo móvel (cena externa, animado). Patrulha de um lado ao outro.
## Hurtbox em cima da cabeça: pisar mata. Hitbox no corpo: encostar machuca.

const SHEET := preload("res://assets/sprites/morcego.png")

@export var speed := 55.0
@export var patrol_range := 96.0

var dir := 1.0
var start_x := 0.0
var time := 0.0
var dead := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hurtbox: Area2D = $Hurtbox
@onready var hitbox: Area2D = $Hitbox
@onready var sfx: AudioStreamPlayer = $Sfx


func _ready() -> void:
	start_x = global_position.x
	time = randf() * TAU
	dir = 1.0 if randf() > 0.5 else -1.0
	sprite.sprite_frames = SpriteUtil.build_frames(SHEET, Vector2i(24, 16), {
		"fly": {"frames": [0, 1, 2, 3, 2, 1], "fps": 10.0},
	})
	sprite.play("fly")


func _physics_process(delta: float) -> void:
	if dead:
		return
	time += delta
	velocity.x = dir * speed
	velocity.y = sin(time * 3.0) * 28.0
	move_and_slide()
	var off := global_position.x - start_x
	if is_on_wall() or (absf(off) > patrol_range and signf(off) == dir):
		dir = -dir
	sprite.flip_h = dir < 0.0
	# Dano por contato (verifica todo frame: se o jogador continuar encostando, machuca de novo)
	for area in hitbox.get_overlapping_areas():
		var p := area.get_parent()
		if p != null and p.has_method("take_damage"):
			p.call("take_damage", 1, global_position.x)


func stomped() -> void:
	if dead:
		return
	dead = true
	Game.add_score(200)
	hitbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	sfx.play()
	sprite.stop()
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(self, "position:y", position.y + 60.0, 0.5)
	tw.tween_callback(queue_free)
