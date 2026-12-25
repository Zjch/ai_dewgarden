extends SceneTree

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--sandbox") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("exercise")

func exercise() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.sound.music(true)
	await create_timer(0.35).timeout
	if not game.sound.bed.playing:
		printerr("Music failed")
		quit(1)
		return
	game.sound.play("build")
	await create_timer(0.25).timeout
	game.sound.play("shot")
	await create_timer(0.2).timeout
	game.sound.play("hit")
	await create_timer(0.4).timeout
	print("Playback position ",game.sound.bed.get_playback_position())
	game.dispatch("quit")
	await create_timer(2).timeout
	printerr("Quit failed")
	quit(1)
