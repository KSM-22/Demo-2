extends Node2D
## Fases da torre. Lê o mapa de MapData, desenha com TileMap (autotile de pedra)
## e instancia jogador, itens, inimigos, espinhos e o P. Diddy / 50 Cent.

const TILE := 32
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const GEM_SCENE := preload("res://scenes/gem.tscn")
const BAT_SCENE := preload("res://scenes/bat.tscn")
const SPIKE_SCENE := preload("res://scenes/spike.tscn")
const DIDDY_SCENE := preload("res://scenes/diddy.tscn")
const FIFTY_SCENE := preload("res://scenes/fifty.tscn")
const HUD_SCENE := preload("res://scenes/hud.tscn")

const TEX_SKY := preload("res://assets/tiles/ceu.png")
const TEX_WALL_BG := preload("res://assets/tiles/parede_fundo.png")
const TEX_DOOR := preload("res://assets/deco/porta.png")
const TEX_WINDOW := preload("res://assets/deco/janela.png")
const TEX_BANNER_RED := preload("res://assets/deco/bandeira_vermelha.png")
const TEX_BANNER_BLUE := preload("res://assets/deco/bandeira_azul.png")
const TEX_CHAIN := preload("res://assets/deco/corrente.png")
const TEX_CHANDELIER := preload("res://assets/deco/lustre.png")
const TEX_TORCH := preload("res://assets/deco/tocha_suporte.png")
const TEX_FLAME := preload("res://assets/deco/chama.png")
const TEX_GATE := preload("res://assets/deco/viga_portao.png")
const SND_SWITCH := preload("res://assets/audio/interruptor.wav")

const STONE_SOURCE := 0
const WOOD_SOURCE := 1
const TERRAIN_SET := 0
const TERRAIN_STONE := 0

const INTERIOR_X := 2   # coluna onde começa o interior (parede de 2 tiles)
const INTERIOR_W := 20

var rows: Array = []
var world_w := 0
var world_h := 0
var top_height := 0
var floor_count := 6
var current_phase := 1
var player: Player
var diddy: Diddy
var diddy_clone: Diddy
var fifty: Fifty
var hud: CanvasLayer
var gate: StaticBody2D
var gate_shape: CollisionShape2D
var dark_overlay: ColorRect
var sfx_switch: AudioStreamPlayer
var phase_goal: Area2D
var phase_2_boss_area: Area2D
var boss_started := false
var dark_started := false
var goal_started := false

@onready var tile_map: TileMap = $TileMap
@onready var background: Node2D = $Background
@onready var decor: Node2D = $Decor
@onready var hazards: Node2D = $Hazards
@onready var items: Node2D = $Items
@onready var enemies: Node2D = $Enemies
@onready var actors: Node2D = $Actors


func _ready() -> void:
	current_phase = Game.current_phase
	rows = MapData.ROWS if current_phase == 1 else MapData.PHASE_2_ROWS
	top_height = MapData.TOP_HEIGHT if current_phase == 1 else rows.size() - 1
	floor_count = 6 if current_phase == 1 else ceili(float(top_height) / 8.0)
	if current_phase == 1:
		Game.new_run()
	world_w = rows[0].length() * TILE
	world_h = rows.size() * TILE
	_build_background()
	_build_tiles()
	_spawn_entities()
	if current_phase == 1:
		_build_decor()
		_build_top_room()
	_setup_hud()
	if current_phase == 2:
		_setup_phase_2()


func _process(_delta: float) -> void:
	if player == null:
		return
	# Andar atual (1 andar = 8 tiles de altura)
	var feet_y := player.global_position.y + 12.0
	var h_tiles := (top_height * TILE - feet_y) / float(TILE)
	hud.call("set_floor", clampi(int(floor(h_tiles / 8.0)) + 1, 1, floor_count), floor_count)
	if Input.is_action_just_pressed("restart"):
		Game.new_run()
		get_tree().reload_current_scene()


# ---------------------------------------------------------------- helpers
func tx(x: float) -> float:   # x do interior (0..19) -> pixel
	return (x + INTERIOR_X) * TILE


func ty(h: float) -> float:   # altura em tiles acima do chão -> pixel (topo)
	return (top_height - h) * TILE


func cell_center(c: int, r: int) -> Vector2:
	return Vector2(c * TILE + TILE * 0.5, r * TILE + TILE * 0.5)


func cell_feet(c: int, r: int) -> Vector2:
	return Vector2(c * TILE + TILE * 0.5, (r + 1) * TILE)


# ---------------------------------------------------------------- cenário
func _build_background() -> void:
	var sky := TextureRect.new()
	sky.texture = TEX_SKY
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.size = Vector2(world_w, world_h)
	background.add_child(sky)

	var wall := TextureRect.new()
	wall.texture = TEX_WALL_BG
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.stretch_mode = TextureRect.STRETCH_TILE
	if current_phase == 1:
		var top := ty(48.0)
		wall.position = Vector2(INTERIOR_X * TILE, top)
		wall.size = Vector2(INTERIOR_W * TILE, ty(0.0) - top)
	else:
		wall.size = Vector2(world_w, world_h)
	background.add_child(wall)


func _build_tiles() -> void:
	var stone_cells: Array[Vector2i] = []
	for r in rows.size():
		var line: String = rows[r]
		for c in line.length():
			match line[c]:
				"#":
					stone_cells.append(Vector2i(c, r))
				"=":
					tile_map.set_cell(0, Vector2i(c, r), WOOD_SOURCE, Vector2i(c % 4, 0))
	# AutoTile: o Terrain "Pedra" escolhe sozinho a variante certa de cada tile
	tile_map.set_cells_terrain_connect(0, stone_cells, TERRAIN_SET, TERRAIN_STONE)


# ---------------------------------------------------------------- entidades
func _spawn_entities() -> void:
	for r in rows.size():
		var line: String = rows[r]
		for c in line.length():
			match line[c]:
				"P":
					player = PLAYER_SCENE.instantiate()
					player.position = cell_feet(c, r) - Vector2(0, 12)
					actors.add_child(player)
				"g":
					_spawn(GEM_SCENE, items, cell_center(c, r))
				"b":
					_spawn(BAT_SCENE, enemies, cell_center(c, r))
				"^":
					_spawn(SPIKE_SCENE, hazards, cell_center(c, r))
				"D":
					diddy = DIDDY_SCENE.instantiate()
					diddy.position = cell_feet(c, r)
					actors.add_child(diddy)
				"C":
					diddy_clone = DIDDY_SCENE.instantiate()
					diddy_clone.position = cell_feet(c, r)
					actors.add_child(diddy_clone)
				"F":
					fifty = FIFTY_SCENE.instantiate()
					fifty.position = cell_feet(c, r)
					actors.add_child(fifty)
	player.set_camera_limits(0, 0, world_w, world_h)
	player.died.connect(_on_player_died)


func _spawn(scene: PackedScene, parent: Node, pos: Vector2) -> Node:
	var n: Node2D = scene.instantiate()   # a mesma cena instanciada várias vezes
	n.position = pos
	parent.add_child(n)
	return n


# ---------------------------------------------------------------- decoração
func _sprite(tex: Texture2D, pos: Vector2, centered := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = centered
	s.position = pos
	decor.add_child(s)
	return s


func _build_decor() -> void:
	# porta do térreo
	_sprite(TEX_DOOR, Vector2(tx(0.0) + 8, ty(0.0) - TEX_DOOR.get_height()))
	# janelas
	for w in [Vector2(17, 6.8), Vector2(0.5, 22.8), Vector2(17, 38.8)]:
		_sprite(TEX_WINDOW, Vector2(tx(w.x), ty(w.y)))
	# tochas (uma por andar, alternando as paredes)
	for i in 6:
		var left := i % 2 == 0
		var px := tx(0.0) + 8.0 if left else tx(20.0) - 8.0
		var py := ty(i * 8.0 + 4.5)
		_sprite(TEX_TORCH, Vector2(px, py), true)
		var flame := AnimatedSprite2D.new()
		flame.sprite_frames = SpriteUtil.build_frames(TEX_FLAME, Vector2i(16, 16), {
			"burn": {"frames": [0, 1, 2, 3], "fps": 8.0},
		})
		flame.position = Vector2(px, py - 10)
		decor.add_child(flame)
		flame.play("burn")
	# sala do P. Diddy: bandeiras e lustre
	_sprite(TEX_BANNER_RED, Vector2(tx(5.0), ty(47.0)))
	_sprite(TEX_BANNER_BLUE, Vector2(tx(11.0), ty(47.0)))
	_sprite(TEX_CHAIN, Vector2(tx(9.5) - 8, ty(47.0)))
	_sprite(TEX_CHANDELIER, Vector2(tx(9.5) - 35, ty(47.0) + 28))


func _build_top_room() -> void:
	_build_gate(Vector2(tx(14.0), ty(43.0)))

	# Quartinho escuro para revelar a cópia do P. Diddy
	dark_overlay = ColorRect.new()
	dark_overlay.color = Color(0, 0, 0, 0.97)
	dark_overlay.position = Vector2(tx(15.0), ty(47.0))
	dark_overlay.size = Vector2(5 * TILE, 7 * TILE)
	dark_overlay.z_index = 5
	dark_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark_overlay)

	sfx_switch = AudioStreamPlayer.new()
	sfx_switch.stream = SND_SWITCH
	add_child(sfx_switch)

	# Gatilhos
	_make_trigger(Rect2(tx(5.0), ty(47.0), 9 * TILE, 7 * TILE), _on_boss_trigger)
	_make_trigger(Rect2(tx(15.0), ty(47.0), 5 * TILE, 7 * TILE), _on_dark_room_entered)

	diddy.was_defeated.connect(_on_diddy_defeated)


func _build_gate(pos: Vector2) -> void:
	gate = StaticBody2D.new()
	gate.collision_layer = 1
	gate.collision_mask = 0
	gate.position = pos
	gate_shape = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(TILE, TILE * 3)
	gate_shape.shape = rs
	gate_shape.position = Vector2(TILE * 0.5, TILE * 1.5)
	gate.add_child(gate_shape)
	var spr := Sprite2D.new()
	spr.texture = TEX_GATE
	spr.centered = false
	gate.add_child(spr)
	actors.add_child(gate)


func _setup_phase_2() -> void:
	_build_gate(Vector2(7 * TILE, 3 * TILE))
	phase_2_boss_area = _make_trigger(
		Rect2(diddy.position.x - TILE * 3, diddy.position.y - TILE * 3, TILE * 6, TILE * 6),
		_on_phase_2_boss_entered
	)
	phase_2_boss_area.body_exited.connect(_on_phase_2_boss_exited)
	phase_goal = _make_trigger(
		Rect2(fifty.position.x - TILE * 1.5, fifty.position.y - TILE * 2.5, TILE * 3, TILE * 3),
		_on_phase_2_goal
	)
	phase_goal.monitoring = false
	diddy.was_defeated.connect(_on_diddy_defeated)


func _make_trigger(rect: Rect2, callback: Callable) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2  # corpo do jogador
	a.position = rect.position + rect.size * 0.5
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	cs.shape = rs
	a.add_child(cs)
	a.body_entered.connect(callback)
	add_child(a)
	return a


# ---------------------------------------------------------------- HUD
func _setup_hud() -> void:
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	player.hp_changed.connect(func(hp: int): hud.call("set_hp", hp))
	Game.score_changed.connect(func(v: int): hud.call("set_score", v))


# ---------------------------------------------------------------- eventos
func _on_boss_trigger(body: Node2D) -> void:
	if boss_started or not (body is Player):
		return
	boss_started = true
	diddy.appear()
	hud.call("show_boss")


func _on_phase_2_boss_entered(body: Node2D) -> void:
	if not (body is Player) or diddy.is_defeated:
		return
	if not boss_started:
		boss_started = true
		diddy.appear()
		hud.call("show_boss")
	else:
		hud.call("set_boss_visibility", true)


func _on_phase_2_boss_exited(body: Node2D) -> void:
	if not (body is Player) or diddy.is_defeated or not boss_started:
		return
	hud.call("set_boss_visibility", false)


func _on_diddy_defeated() -> void:
	hud.call("hide_boss")
	if current_phase == 2:
		phase_goal.monitoring = true
	var tw := create_tween()
	tw.tween_property(gate, "modulate:a", 0.0, 0.5)
	gate_shape.set_deferred("disabled", true)


func _on_dark_room_entered(body: Node2D) -> void:
	if dark_started or not (body is Player):
		return
	dark_started = true
	await get_tree().create_timer(1.2).timeout
	sfx_switch.play()                       # clique do interruptor
	var tw := create_tween()
	tw.tween_property(dark_overlay, "color:a", 0.0, 0.25)  # a luz liga!
	await tw.finished
	await diddy_clone.say_dialogue("O Fifty Dólares está em outro castelo!")
	player.set_controls_enabled(false)
	hud.call("fade_to", 1.0, 1.0)
	await get_tree().create_timer(1.1).timeout
	if current_phase == 1:
		Game.current_phase = 2
		get_tree().change_scene_to_file("res://scenes/level.tscn")
	else:
		Game.finished = true
		get_tree().change_scene_to_file("res://scenes/title.tscn")


func _on_phase_2_goal(body: Node2D) -> void:
	if goal_started or not (body is Player):
		return
	goal_started = true
	player.set_controls_enabled(false)
	fifty.thank()
	await fifty.thanks_finished
	hud.call("fade_to", 1.0, 1.0)
	await get_tree().create_timer(1.1).timeout
	Game.finished = true
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _on_player_died(reason: String) -> void:
	hud.call("show_message", "VOCÊ MORREU!\n" + reason)
	await get_tree().create_timer(2.0).timeout
	Game.new_run()
	get_tree().reload_current_scene()  # reinicia a fase atual
