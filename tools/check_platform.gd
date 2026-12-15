extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func run() -> void:
	var arena=load("res://generated/arena.tscn").instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.master_volume=.37
	arena._on_focus_lost()
	check(AudioServer.is_bus_mute(0),"Menu focus loss mutes all sound")
	arena._on_focus_gained()
	check(not AudioServer.is_bus_mute(0),"Menu focus gain restores audio")
	arena.start_round()
	arena._on_focus_lost()
	var elapsed: float=arena.elapsed
	var health: int=arena.health
	for i in range(120): arena._physics_process(1.0/60)
	check(arena.mode=="pause" and arena.elapsed==elapsed and arena.health==health,"Combat freezes on focus loss")
	arena._on_focus_gained()
	check(AudioServer.is_bus_mute(0) and arena.mode=="pause","Focus gain waits for Resume")
	arena.resume_game()
	check(not AudioServer.is_bus_mute(0) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(0)),.37),"Resume restores the chosen volume")
	arena.open_shop()
	arena._on_focus_lost()
	arena._on_focus_gained()
	arena.close_shop()
	check(arena.mode=="pause" and AudioServer.is_bus_mute(0),"Armory cannot bypass focus pause")
	arena.master_volume=0
	arena.resume_game()
	check(AudioServer.is_bus_mute(0),"Resume preserves a player's zero volume")
	arena.master_volume=.37
	arena.resume_game()
	arena._on_ad_started()
	check(arena.mode=="pause" and arena.ad_active and AudioServer.is_bus_mute(0),"Ad start pauses and mutes")
	elapsed=arena.elapsed
	arena.primary_action()
	arena.resume_game()
	arena._physics_process(1.0)
	check(arena.mode=="pause" and arena.elapsed==elapsed,"No action resumes combat during an ad")
	arena._on_focus_lost()
	arena._on_focus_gained()
	check(AudioServer.is_bus_mute(0),"Ad stays muted across focus changes")
	arena._on_ad_finished()
	check(not arena.ad_active and arena.mode=="pause","Ad finish waits for pointer-lock Resume")
	arena.resume_game()
	check(arena.mode=="play" and not AudioServer.is_bus_mute(0),"Resume after ad restores play and audio")
	arena.master_volume=0
	arena._on_ad_started()
	arena._on_ad_finished()
	arena.resume_game()
	check(AudioServer.is_bus_mute(0),"Ad lifecycle preserves zero volume")
	arena.queue_free()
	await process_frame
	print("Platform focus/audio checks: %d failures" % failures)
	quit(1 if failures else 0)
