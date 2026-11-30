extends Node
## Autoload "Game": estado global (pontuação, mortes), entrada de teclado e créditos.

signal score_changed(value: int)

## >>> TROQUE PELO SEU NOME <<<
const AUTHOR_NAME := "Pablo Barbosa"

var score := 0
var deaths := 0
var finished := false  # true depois de salvar o 50 Cent (a tela de título vira a tela de fim de jogo)
var current_phase := 1


func _ready() -> void:
	_setup_input()
	_setup_music()


func new_run() -> void:
	score = 0
	score_changed.emit(score)


func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)


# As ações de entrada são registradas por código para o projeto abrir sem configurar nada.
func _setup_input() -> void:
	_add_action("move_left", [KEY_LEFT, KEY_A])
	_add_action("move_right", [KEY_RIGHT, KEY_D])
	_add_action("jump", [KEY_SPACE, KEY_UP, KEY_W, KEY_Z])
	_add_action("restart", [KEY_R])


func _add_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

const MUSIC := preload("res://assets/audio/musica.mp3")

var music_player: AudioStreamPlayer



func _setup_music() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.stream = MUSIC
	music_player.volume_db = -8.0   # mais baixo que os efeitos
	add_child(music_player)
	music_player.play()
