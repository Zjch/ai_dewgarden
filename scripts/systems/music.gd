extends Node

const CUES := {"build":preload("res://assets/audio/build.wav"),"hit":preload("res://assets/audio/hit.wav"),"shot":preload("res://assets/audio/shot.wav")}
var bed := AudioStreamPlayer.new()
var voices := []
var last := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_child(bed)
	bed.stream=preload("res://assets/audio/garden.wav")
	bed.volume_db=-10
	bed.finished.connect(bed.play)
	for i in 10:
		var player := AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)

func silence() -> void:
	bed.stop()
	for voice in voices: voice.stop()

func music(on: bool) -> void:
	if DisplayServer.get_name()=="headless": return
	if on and not bed.playing: bed.play()
	elif not on: bed.stop()

func play(cue: String, pitch:=1.0) -> void:
	if DisplayServer.get_name()=="headless": return
	var now := Time.get_ticks_msec()
	if now-last.get(cue,-1000)<{"build":60,"hit":220,"shot":120}[cue]: return
	for player in voices:
		if player.playing: continue
		last[cue]=now
		player.stream=CUES[cue]
		player.pitch_scale=pitch*rng.randf_range(0.94,1.05)
		player.volume_db={"build":-10,"hit":-14,"shot":-17}[cue]
		player.play()
		return
