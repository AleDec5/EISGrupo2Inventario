extends Node

enum SFX {
	CLICK_1,
	CLICK_2,
	SOLTAR,
	CANCELAR,
}

const SONIDOS: Dictionary = {
	SFX.CLICK_1: preload("res://Assets/Sonidos/ClickSound1.mp3"),
	SFX.CLICK_2: preload("res://Assets/Sonidos/ClickSound2.mp3"),
	SFX.SOLTAR: preload("res://Assets/Sonidos/SoltarSound1.mp3"),
	SFX.CANCELAR: preload("res://Assets/Sonidos/CancelSound1.mp3"),
}

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.max_polyphony = 6
	# Si tienes un bus llamado "SFX" en la pestaña Audio, descomenta la siguiente línea:
	# _player.bus = &"SFX"
	add_child(_player)


func reproducir(sfx: SFX, variacion_pitch: float = 0.0) -> void:
	var stream: AudioStream = SONIDOS.get(sfx)
	if stream == null:
		return
	_player.stream = stream
	_player.pitch_scale = randf_range(1.0 - variacion_pitch, 1.0 + variacion_pitch) if variacion_pitch > 0.0 else 1.0
	_player.play()
