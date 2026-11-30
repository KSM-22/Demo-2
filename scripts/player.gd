class_name Player
extends CharacterBody2D

signal hp_changed(hp: int)
signal died(reason: String)

const SPEED := 170.0
const ACCEL_GROUND := 1800.0
const ACCEL_AIR := 950.0
const FRICTION_GROUND := 2200.0
const GRAVITY := 1300.0
const JUMP_VELOCITY := -405
const JUMP_CUT := 0.45        
const MAX_FALL_SPEED := 720.0
const COYOTE_TIME := 0.06
const JUMP_BUFFER := 0.08
const STOMP_BOUNCE := -330.0
const MAX_HP := 3
const INVULN_TIME := 1.2
const HURT_TIME := 0.35
const FALL_LIMIT := 5 * 32.0

const SHEET := preload("res://assets/sprites/personagens.png")
# Índices dos frames na spritesheet (grade 4x5 de 32x32). Ajuste aqui se quiser trocar a animação.
const ANIMS := {
	"idle": {"frames": [0], "fps": 1.0},
	"walk": {"frames": [1, 2, 3, 4, 5, 6, 7], "fps": 12.0},
	"jump": {"frames": [10], "fps": 1.0},
	"hurt": {"frames": [14], "fps": 1.0},
}

var hp := MAX_HP
var dead := false
var controls_enabled := true
var facing := 1.0
var coyote := 0.0
var jump_buffer := 0.0
var invuln := 0.0
var hurt_timer := 0.0
var stomp_grace := 0.0
var peak_y := 0.0
var was_on_floor := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var body_shape: CollisionShape2D = $Body
@onready var hurtbox: Area2D = $Hurtbox
@onready var hitbox: Area2D = $Hitbox
@onready var camera: Camera2D = $Camera
@onready var sfx_jump: AudioStreamPlayer = $SfxJump
@onready var sfx_hurt: AudioStreamPlayer = $SfxHurt
@onready var sfx_die: AudioStreamPlayer = $SfxDie


func _ready() -> void:
	sprite.sprite_frames = SpriteUtil.build_frames(SHEET, Vector2i(32, 32), ANIMS)
	sprite.play("idle")
	hitbox.area_entered.connect(_on_hitbox_area_entered)
	peak_y = global_position.y


func set_camera_limits(left: int, top: int, right: int, bottom: int) -> void:
	camera.limit_left = left
	camera.limit_top = top
	camera.limit_right = right
	camera.limit_bottom = bottom
	camera.reset_smoothing()


func set_controls_enabled(value: bool) -> void:
	controls_enabled = value
	if not value:
		velocity.x = 0.0


func _physics_process(delta: float) -> void:
	if dead:
		return

	invuln = maxf(invuln - delta, 0.0)
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	stomp_grace = maxf(stomp_grace - delta, 0.0)
	jump_buffer = maxf(jump_buffer - delta, 0.0)

	var on_floor := is_on_floor()
	coyote = COYOTE_TIME if on_floor else maxf(coyote - delta, 0.0)

	if controls_enabled and Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER

	if not on_floor:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)

	# Movimento horizontal
	if hurt_timer <= 0.0:
		var dir := 0.0
		if controls_enabled:
			dir = Input.get_axis("move_left", "move_right")
		if dir != 0.0:
			var acc := ACCEL_GROUND if on_floor else ACCEL_AIR
			velocity.x = move_toward(velocity.x, dir * SPEED, acc * delta)
			facing = signf(dir)
		else:
			var fr := FRICTION_GROUND if on_floor else ACCEL_AIR * 0.5
			velocity.x = move_toward(velocity.x, 0.0, fr * delta)

	# Pulo
	if controls_enabled and hurt_timer <= 0.0 and jump_buffer > 0.0 and coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		jump_buffer = 0.0
		coyote = 0.0
		sfx_jump.play()
	if controls_enabled and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	move_and_slide()
	_track_fall()
	_update_animation()


func _track_fall() -> void:
	var now_on_floor := is_on_floor()
	if not now_on_floor:
		if was_on_floor:
			peak_y = global_position.y
		peak_y = minf(peak_y, global_position.y)
	else:
		if not was_on_floor:
			var fell := global_position.y - peak_y
			if fell > FALL_LIMIT:
				die("Você quebrous as pernas!")
		peak_y = global_position.y
	was_on_floor = now_on_floor


func _update_animation() -> void:
	sprite.flip_h = facing < 0.0
	var anim := "idle"
	if hurt_timer > 0.0:
		anim = "hurt"
	elif not is_on_floor():
		anim = "jump"
	elif absf(velocity.x) > 10.0:
		anim = "walk"
	if sprite.animation != anim:
		sprite.play(anim)
	if invuln > 0.0 and int(invuln * 14.0) % 2 == 0:
		sprite.modulate.a = 0.35
	else:
		sprite.modulate.a = 1.0


# Chamado por inimigos/espinhos (hitbox deles encostando na hurtbox do jogador).
func take_damage(amount: int, from_x: float) -> void:
	if dead or invuln > 0.0 or stomp_grace > 0.0:
		return
	hp = maxi(hp - amount, 0)
	hp_changed.emit(hp)
	if hp <= 0:
		die("Acabou a sua vida!")
		return
	sfx_hurt.play()
	invuln = INVULN_TIME
	hurt_timer = HURT_TIME
	var push := signf(global_position.x - from_x)
	if push == 0.0:
		push = -facing
	velocity = Vector2(push * 170.0, -240.0)


func die(reason: String) -> void:
	if dead:
		return
	dead = true
	Game.deaths += 1
	velocity = Vector2.ZERO
	sprite.modulate.a = 1.0
	sprite.play("hurt")
	sfx_die.play()
	body_shape.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	died.emit(reason)
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 40.0, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", position.y + 500.0, 1.0).set_ease(Tween.EASE_IN)


# Hitbox dos pés encostou na hurtbox de um alvo "pisável" (morcego, P. Diddy).
func _on_hitbox_area_entered(area: Area2D) -> void:
	if dead or velocity.y < -100.0:
		return
	var target := area.get_parent()
	if target != null and target.has_method("stomped"):
		target.call("stomped")
		velocity.y = STOMP_BOUNCE
		stomp_grace = 0.15
		peak_y = global_position.y
