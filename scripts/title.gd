extends Control
## Tela de título. Depois de salvar o 50 Cent ela vira a tela de fim de jogo (GAME OVER) com os créditos.

const SHEET := preload("res://assets/sprites/personagens.png")
const BG := preload("res://assets/tiles/parede_fundo.png")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var vp := get_viewport().get_visible_rect().size

	var bg := TextureRect.new()
	bg.texture = BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.size = vp
	add_child(bg)

	var won := Game.finished
	var title := "FIM DE JOGO" if won else "FAT SHADY"
	var sub := "Fifty Dólares foi resgatado!  GAME OVER" if won else "e a Torre do Diddy"
	add_child(_label(title, Vector2(0, 22), Vector2(vp.x, 50), 44, Color(1, 0.85, 0.3)))
	add_child(_label(sub, Vector2(0, 76), Vector2(vp.x, 26), 18, Color.WHITE))
	if won:
		add_child(_label("Pontos: %d    Quedas/mortes: %d" % [Game.score, Game.deaths], Vector2(0, 104), Vector2(vp.x, 24), 16, Color(0.8, 1, 0.8)))
	else:
		add_child(_label("← → ou A D: andar    ESPAÇO/↑/W: pular    R: reiniciar", Vector2(0, 104), Vector2(vp.x, 24), 14, Color(0.8, 0.9, 1)))

	# Personagens
	add_child(_portrait(0, Vector2(70, 40)))
	add_child(_portrait(15, Vector2(vp.x - 70 - 96, 40)))

	# Botão
	var btn := Button.new()
	btn.text = "JOGAR DE NOVO (ENTER)" if won else "JOGAR (ENTER)"
	btn.size = Vector2(260, 40)
	btn.position = Vector2((vp.x - 260) * 0.5, 140)
	btn.add_theme_font_size_override("font_size", 16)
	btn.pressed.connect(_start)
	add_child(btn)
	btn.grab_focus()

	# Créditos
	var credits := "CRÉDITOS\n" \
		+ "Jogo por: %s\n" % Game.AUTHOR_NAME \
		+ "Ideia e sprites dos personagens: %s\n" % Game.AUTHOR_NAME \
		+ "Tilesets do castelo: rubberduck (opengameart.org/users/rubberduck)\n" \
		+ "Parte do código: Claude (Anthropic)\n" \
		+ "Morcego, espinhos, corações e efeitos sonoros: gerados por código com o Claude\n" \
		+ "Som do \"hee hee\": compartilhado por  isaiah29 em (https://www.myinstants.com/pt/instant/michael-jackson-hee-hee-40277/)\n" \
		+ "Musica por Universe 8 bit: (https://www.youtube.com/watch?v=w9uDuFFOsv8&list=RDw9uDuFFOsv8&start_radio=1) "
	var panel := _label(credits, Vector2(30, 200), Vector2(vp.x - 60, 210), 14, Color.WHITE)
	panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.65)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("normal", sb)
	add_child(panel)


func _label(text: String, pos: Vector2, sz: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _portrait(frame: int, pos: Vector2) -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = SHEET
	at.region = Rect2((frame % 4) * 32, (frame / 4) * 32, 32, 32)
	var tr := TextureRect.new()
	tr.texture = at
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = Vector2(96, 96)
	tr.position = pos
	return tr


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_start()


func _start() -> void:
	Game.finished = false
	Game.current_phase = 1
	get_tree().change_scene_to_file("res://scenes/level.tscn")
