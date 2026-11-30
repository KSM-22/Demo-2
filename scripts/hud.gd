extends CanvasLayer
## Interface: corações (vida), pontuação, andar atual, barras de vida do P. Diddy e mensagens.
## Fica em um CanvasLayer, então acompanha a tela/jogador o tempo todo.

const HEART_FULL := preload("res://assets/ui/coracao_cheio.png")
const HEART_EMPTY := preload("res://assets/ui/coracao_vazio.png")
const BAR_WIDTH := 520.0
const BAR_HEIGHT := 30.0

var hearts: Array[TextureRect] = []
var score_label: Label
var floor_label: Label
var msg_label: Label
var boss_root: Control
var boss_fills: Array[ColorRect] = []
var fade_rect: ColorRect


func _ready() -> void:
	layer = 10
	var vp := get_viewport().get_visible_rect().size

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Corações
	var box := HBoxContainer.new()
	box.position = Vector2(8, 6)
	root.add_child(box)
	for i in 3:
		var tr := TextureRect.new()
		tr.texture = HEART_FULL
		tr.custom_minimum_size = Vector2(28, 28)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(tr)
		hearts.append(tr)

	# Pontuação e andar
	score_label = _make_label(Vector2(vp.x - 208, 6), Vector2(200, 24), 18, HORIZONTAL_ALIGNMENT_RIGHT)
	floor_label = _make_label(Vector2(vp.x - 208, 28), Vector2(200, 20), 13, HORIZONTAL_ALIGNMENT_RIGHT)
	root.add_child(score_label)
	root.add_child(floor_label)
	set_score(Game.score)
	set_floor(1)

	# Barras do chefe (3 barras GRANDES)
	boss_root = Control.new()
	boss_root.visible = false
	boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_root)
	var title := _make_label(Vector2(0, 34), Vector2(vp.x, 22), 16, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = "P. DIDDY"
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	boss_root.add_child(title)
	for i in 3:
		var frame := ColorRect.new()
		frame.color = Color(0, 0, 0, 0.85)
		frame.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
		frame.position = Vector2((vp.x - BAR_WIDTH) * 0.5, 60 + i * (BAR_HEIGHT + 6))
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boss_root.add_child(frame)
		var fill := ColorRect.new()
		fill.color = Color(0.85, 0.12, 0.12)
		fill.position = Vector2(3, 3)
		fill.size = Vector2(0, BAR_HEIGHT - 6)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(fill)
		boss_fills.append(fill)

	# Mensagem central
	msg_label = _make_label(Vector2(0, vp.y * 0.35), Vector2(vp.x, 90), 28, HORIZONTAL_ALIGNMENT_CENTER)
	msg_label.visible = false
	root.add_child(msg_label)

	# Fade
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)


func _make_label(pos: Vector2, sz: Vector2, font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	return l


func set_hp(hp: int) -> void:
	for i in hearts.size():
		hearts[i].texture = HEART_FULL if i < hp else HEART_EMPTY


func set_score(value: int) -> void:
	score_label.text = "PONTOS: %d" % value


func set_floor(n: int, total: int = 6) -> void:
	floor_label.text = "ANDAR %d/%d" % [n, total]


func show_boss() -> void:
	boss_root.visible = true
	for i in boss_fills.size():
		var fill := boss_fills[i]
		fill.size.x = 0.0
		var tw := create_tween()
		tw.tween_interval(i * 0.25)
		tw.tween_property(fill, "size:x", BAR_WIDTH - 6.0, 0.45)  # enche rapidinho


func set_boss_visibility(value: bool) -> void:
	boss_root.visible = value


func hide_boss() -> void:
	for fill in boss_fills:
		var tw := create_tween()
		tw.tween_property(fill, "size:x", 0.0, 0.2)
	await get_tree().create_timer(0.5).timeout
	boss_root.visible = false


func show_message(text: String, _seconds: float = 1.5) -> void:
	msg_label.text = text
	msg_label.visible = true


func fade_to(alpha: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", alpha, seconds)
