extends SceneTree

const Surface = preload("res://game/surface.gd")
var arena
var failures := 0
var sound_counts := {}

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures+=1
		push_error(message)

func photo(path: String) -> void:
	arena.ui.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func physical(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode=key
	event.physical_keycode=key
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func count_sound(node: Node) -> void:
	if node is AudioStreamPlayer and node.stream!=null:
		sound_counts[node.stream]=sound_counts.get(node.stream,0)+1

func voices(stream: AudioStream) -> int:
	return sound_counts.get(stream,0)

func check_movement_audio() -> void:
	arena.child_entered_tree.connect(count_sound)
	var step: AudioStream=arena.steps[0]
	var base:=voices(step)
	physical(KEY_W,true)
	for i in range(60): arena._physics_process(1.0/60)
	var walk_count:=voices(step)-base
	base+=walk_count
	physical(KEY_SHIFT,true)
	for i in range(60): arena._physics_process(1.0/60)
	var sprint_count:=voices(step)-base
	check(walk_count>0 and sprint_count>walk_count,"Walking and sprinting must play distinct footstep cadences")
	var takeoffs:=voices(arena.JUMP)
	var landings:=voices(arena.LAND)
	physical(KEY_SPACE,true)
	physical(KEY_SPACE,false)
	base=voices(step)
	for i in range(20): arena._physics_process(1.0/60)
	check(voices(arena.JUMP)==takeoffs+1 and voices(step)==base,"Jump cue without airborne footsteps")
	physical(KEY_W,false)
	physical(KEY_SHIFT,false)
	for i in range(45): arena._physics_process(1.0/60)
	check(voices(arena.LAND)==landings+1,"Landing plays exactly once")
	check(arena.atmosphere.stream==arena.atmospheres[0],"Rainport soundscape")

func check_chase() -> void:
	arena.start_round()
	var bot=arena.enemies[0]
	bot.feet=Surface.point(0,-16,-16)
	arena.current_face=5
	arena.feet=Surface.point(5,0,14)
	arena.orientation=Surface.frame(Surface.UP[5],-Surface.BACK[5])
	arena.update_camera()
	arena.routes.track(arena.feet,arena.blocked)
	arena.protection=0
	var crossed_other_wall := false
	for i in range(1500):
		arena.tick_enemy(bot,.06)
		var face:=Surface.district(bot.feet)
		if face!=0 and face!=5: crossed_other_wall=true
		if face==5 and arena.health<100 and bot.feet.distance_to(arena.feet)<9: break
	check(crossed_other_wall and Surface.district(bot.feet)==5 and bot.feet.distance_to(arena.feet)<9,"A hunter must route across walls to a stationary pilot")
	check(arena.health<100,"The hunter must initiate an attack")

func check_stock_and_supplies(images: PackedStringArray) -> void:
	arena.start_round()
	check(arena.ammo==18 and arena.reserves[0]==54,"One loaded magazine and three spare")
	arena.feet=Surface.point(1,0,0)
	arena.orientation=Surface.frame(Surface.UP[1],-Surface.BACK[1])
	arena.current_face=1
	# Keep random pickups away from the firing lane until collection is under test.
	arena.supply_nodes[2].position=Surface.point(1,0,-8)+Surface.UP[1]*.08
	arena.supply_nodes[3].position=Surface.point(1,0,8)+Surface.UP[1]*.08
	arena.jump_height=.33
	arena.pitch=-.03
	arena.update_camera()
	var victim=arena.enemies[0]
	victim.feet=arena.feet-arena.orientation.z*4
	victim.hp=1
	var survivor=arena.enemies[1]
	var before: Transform3D=arena.camera.transform
	arena.kills=arena.total-1
	arena.ammo=1
	arena.reserves[0]=3
	arena.cooldown=0
	arena.fire()
	check(arena.wave==2 and arena.enemies.has(survivor) and arena.camera.transform.is_equal_approx(before) and arena.current_face==1,"Wave change preserves camera, district, jump and living enemies")
	check(arena.ammo==0 and arena.reload_time>0,"The final round starts reloading immediately, even across waves")
	arena._physics_process(1.2)
	check(arena.ammo==3 and arena.reserves[0]==0,"Partial final reload must use only the remaining rounds")
	if images.size()>0:
		arena.health=60
		await photo(images[0]+"/supplies.png")
	arena.ammo=0
	arena.reload()
	check(arena.reload_time==0,"An empty reserve cannot reload")
	var med=arena.supply_nodes[2]
	arena.feet=med.position-Surface.UP[1]*.08
	arena.health=100
	arena.tick_supplies(.01)
	check(med.visible,"Full health leaves the kit in place")
	arena.health=78
	arena.tick_supplies(.01)
	check(arena.health==100 and not med.visible,"Walk-over healing is capped at 100")
	var cache=arena.supply_nodes[3]
	arena.feet=cache.position-Surface.UP[1]*.08
	arena.tick_supplies(.01)
	check(not cache.visible and arena.reserves[0]==18 and arena.reload_time>0,"An ammo cache restarts an empty weapon")
	arena._physics_process(1.2)
	check(arena.ammo==18 and arena.reserves[0]==0,"Cache reload conserves rounds")
	arena.tick_supplies(25)
	check(cache.visible and med.visible,"Consumed supplies return to the district")
	arena.credits=1000
	arena.open_shop()
	for id in [3,4,5]:
		arena.choose_weapon(id)
		check(arena.weapon==id and arena.reserves[id]==3*arena.WEAPONS[id].mag,"New weapon issued with finite magazines")
	arena.choose_weapon(4)
	arena.close_shop()
	arena.feet=Surface.point(1,0,0)
	arena.update_camera()
	survivor.feet=arena.feet-arena.orientation.z*4
	survivor.hp=9
	arena.cooldown=0
	arena.fire()
	check(arena.ammo==5 and survivor.hp==3,"Shotgun fires six close-range pellets for one shell")

func check_sword(images: PackedStringArray) -> void:
	arena.start_round()
	arena.ammo=6
	arena.reserves[0]=20
	arena.reload()
	physical(KEY_Q,true)
	physical(KEY_Q,false)
	check(arena.sword.visible and not arena.gun.visible and arena.reload_time==0,"Drawing the sword interrupts a reload")
	var bot=arena.enemies[0]
	var forward: Vector3=-arena.orientation.z
	bot.hp=9
	bot.feet=arena.feet-forward*1.5
	arena.strike_sword()
	bot.feet=arena.feet+forward*3.0
	arena.strike_sword()
	bot.feet=arena.feet+forward*1.6
	arena.obstacles.append(AABB(arena.feet+Vector3(-1,0,-1.1),Vector3(2,3,.2)))
	arena.strike_sword()
	arena.obstacles.pop_back()
	check(bot.hp==9,"Sword strikes respect facing, reach and cover")
	arena.pose(bot)
	if images.size()>0: await photo(images[0]+"/sword.png")
	arena.cooldown=0
	var click := InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	arena._input(click)
	arena._physics_process(.10)
	check(bot.hp==9 and arena.swing_left>0,"A short click starts the windup before damage")
	arena.pause_game()
	arena._physics_process(.3)
	arena.resume_game()
	check(bot.hp==9,"A paused swing cannot hit")
	arena._physics_process(.15)
	check(bot.hp==5,"Blade contact deals four damage")
	if images.size()>0: await photo(images[0]+"/slash.png")
	arena._physics_process(.16)
	check(bot.hp==5,"One swing hits only once")
	arena.kills=arena.total-1
	bot.hp=1
	bot.feet=arena.feet+forward*1.6
	var origin: Vector3=arena.feet
	arena.strike_sword()
	check(arena.wave==2 and arena.credits==10 and arena.feet==origin and arena.sword.visible,"Sword kill pays its bounty and advances the wave in place")
	physical(KEY_Q,true)
	physical(KEY_Q,false)
	check(arena.gun.visible and not arena.sword.visible and arena.ammo==6 and arena.reserves[0]==20,"Sheathing restores the gun with its original ammunition")
	arena.ammo=0
	arena.cycle_weapon(1)
	arena.cooldown=0
	arena.fire()
	check(arena.swing_left>0 and arena.ammo==0,"The sword can swing with an empty gun")
	arena.cycle_weapon(1)
	check(arena.swing_left==0 and arena.reload_time>0,"Returning to an empty gun cancels the swing and starts its reload")

func wheel(button: MouseButton, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index=button
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func check_weapon_cycle() -> void:
	arena.start_round()
	arena.ammo=3
	arena.credits=40
	arena.open_shop()
	arena.choose_weapon(3)
	arena.ammo=5
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check(arena.weapon==3 and not arena.sword.visible,"Scrolling in the shop preserves the equipped weapon")
	arena.close_shop()
	wheel(MOUSE_BUTTON_WHEEL_UP)
	check(arena.weapon==0 and arena.ammo==3,"Wheel up skips locked guns and restores the carbine magazine")
	wheel(MOUSE_BUTTON_WHEEL_UP,false)
	check(not arena.sword.visible and arena.weapon==0,"Wheel release must not advance again")
	physical(KEY_Q,true)
	physical(KEY_Q,false)
	check(arena.weapon==3 and arena.ammo==5,"Q selects the next owned gun")
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check(arena.sword.visible and not arena.gun.visible,"Wheel down wraps to the sword")
	wheel(MOUSE_BUTTON_WHEEL_UP)
	check(arena.gun.visible and arena.weapon==3 and arena.credits==0,"Reverse cycling wraps to the last purchased gun")

func check_combat_polish(images: PackedStringArray) -> void:
	arena.start_round()
	var target=arena.enemies[0]
	target.feet=arena.feet-arena.orientation.z*4
	target.hp=12
	target.aim_time=.4
	var chest: Vector3=target.feet+arena.orientation.y*1.18
	var head: Vector3=target.feet+arena.orientation.y*1.73
	arena.fire_ray(arena.WEAPONS[0],(chest-arena.camera.position).normalized())
	check(target.hp==11 and target.aim_time==0 and target.stagger>0,"A body hit deals normal damage and interrupts the enemy charge")
	arena.fire_ray(arena.WEAPONS[0],(head-arena.camera.position).normalized())
	check(target.hp==9 and arena.critical_hit,"A precise head hit deals double damage")
	var aim := InputEventMouseButton.new()
	aim.button_index=MOUSE_BUTTON_RIGHT
	aim.pressed=true
	arena._input(aim)
	arena._physics_process(.2)
	check(arena.aim_blend==1 and is_equal_approx(arena.camera.fov,56),"Right mouse smoothly enters aimed view")
	if images.size()>0: await photo(images[0]+"/aim.png")
	aim.pressed=false
	arena._input(aim)
	arena._physics_process(.2)
	check(arena.aim_blend==0 and is_equal_approx(arena.camera.fov,80),"Releasing aim restores the normal field of view")
	arena.damage_enemy(target,100)
	check(arena.effects.fallen.size()==1 and arena.kill_confirm>0,"Defeat starts a visible collapse and kill confirmation")
	arena.pause_game()
	arena._physics_process(2)
	check(arena.effects.fallen.size()==1,"Defeat effects freeze with combat")
	arena.resume_game()
	arena.effects.tick(1.3)
	check(arena.effects.fallen.is_empty() and arena.effects.sparks.is_empty(),"Combat effects expire within their budget")
	var flanker=arena.enemies[1]
	flanker.role=1
	flanker.feet=arena.feet-arena.orientation.z*7
	flanker.aim_time=0
	flanker.stagger=0
	flanker.cooldown=2
	var start: Vector3=flanker.feet
	arena.tick_enemy(flanker,.1)
	check(absf((flanker.feet-start).dot(arena.orientation.x))>.05,"Flankers circle across the player's aim")
	arena.start_round()
	check(arena.enemies[2].hp>arena.enemies[0].hp,"Heavy armor absorbs more damage")
	target=arena.enemies[0]
	target.feet=Surface.point(0,0,-20)
	arena.pose(target)
	check(target.body.get_node("Distant").visible and not target.body.get_node("Spine").visible,"Distant suits use the cheaper silhouette")
	target.feet=arena.feet-arena.orientation.z*4
	arena.pose(target)
	check(not target.body.get_node("Distant").visible and target.body.get_node("Spine").visible,"Detailed armor returns inside combat range")
	if images.size()>0:
		for face in range(6):
			arena.current_face=face
			arena.feet=Surface.point(face,0,23)
			arena.orientation=Surface.frame(Surface.UP[face],-Surface.BACK[face])
			arena.pitch=.10
			arena.update_camera()
			await photo(images[0]+"/district%d.png" % face)
		arena.pause_game()
		arena.ui.options.popup_centered()
		await photo(images[0]+"/settings.png")
		arena.ui.options.hide()
		arena.ui.credits_dialog.popup_centered()
		await photo(images[0]+"/credits.png")
		arena.ui.credits_dialog.hide()

func check_enemy_weapon_progression() -> void:
	arena.start_round()
	var heavy=arena.enemies[2]
	var hunter=arena.enemies[0]
	var flanker=arena.enemies[1]
	check(heavy.weapon_tier==0 and arena.enemy_damage(heavy)==7 and arena.enemy_damage(hunter)==6,"Wave one starts with low-damage compact weapons")
	var forward: Vector3=-arena.orientation.z
	heavy.feet=arena.feet+forward*12
	heavy.cooldown=0
	arena.tick_enemy(heavy,.1)
	check(heavy.aim_time==0 and heavy.moving,"Compact enemies advance when a clear target is out of range")
	arena.start_wave(3)
	heavy.cooldown=0
	arena.tick_enemy(heavy,.1)
	check(heavy.weapon_tier==1 and hunter.weapon_tier==1 and flanker.weapon_tier==0 and heavy.aim_time>0,"Wave three carbines can lock targets beyond compact range")
	arena.start_wave(6)
	heavy.feet=arena.feet+forward*21
	heavy.cooldown=0
	heavy.aim_time=0
	arena.protection=0
	arena.tick_enemy(heavy,.1)
	check(heavy.weapon_tier==2 and heavy.aim_time>.9,"Wave six heavies can charge a shot from long range")
	arena.tick_enemy(heavy,1.2)
	check(arena.health==87,"A wave six heavy deals 13 damage after its charge")
	heavy.aim_time=.01
	heavy.feet=arena.feet+forward*30
	arena.tick_enemy(heavy,.02)
	check(arena.health==87,"A charged attack cannot hit outside weapon range")
	arena.start_wave(101)
	check(arena.enemy_damage(heavy)==27,"Enemy weapon damage stays below one-shot levels in late waves")

func run() -> void:
	arena=load("res://generated/arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var images := OS.get_cmdline_user_args()
	if images.size()>0: await photo(images[0]+"/menu.png")
	arena.start_round()
	if images.size()>0:
		await photo(images[0]+"/play.png")
		arena.districts[0].visible=false
		await photo(images[0]+"/rain_without_streetlights.png")
		arena.districts[0].visible=true
	arena.set_physics_process(false)
	check(arena.enemies.size()>arena.total and arena.spawned<=arena.enemy_budget,"Starting opposition exceeds the kill quota")
	check(arena.districts[0].get_child_count()==16 and arena.districts[2].get_child_count()>16,"Rainport uses street fixtures; Frostline also receives overhead light")
	for f in range(6):
		arena.update_district_atmosphere(Surface.UP[f])
		check(is_equal_approx(arena.headlamp.light_energy,arena.districts[f].get_meta("helmet_energy")),"Face-local helmet fill")
		check(arena.get_node("Night").environment.fog_light_color.is_equal_approx(arena.districts[f].get_meta("fog_color")),"Face-local haze")
	arena.update_district_atmosphere((Vector3.UP+Vector3.LEFT).normalized())
	var edge_energy: float=(float(arena.districts[0].get_meta("helmet_energy"))+float(arena.districts[1].get_meta("helmet_energy")))*.5
	check(is_equal_approx(arena.headlamp.light_energy,edge_energy),"Atmosphere blends at the middle of a curved edge")
	arena.update_camera()
	for weather in ["Rain","Snow","Petals"]:
		var w: CPUParticles3D=arena.get_node(weather)
		var face: int={"Rain":0,"Snow":2,"Petals":1}[weather]
		check(w.emitting and w.basis.y.dot(Surface.UP[face])>.99,"Face-aligned precipitation: "+weather)
	for f in range(6):
		var paint: Label3D = arena.get_node("Paint%d" % (f*2))
		check(paint.basis.z.dot(Surface.UP[f])>.99,"Road stencil must face into district %d" % f)
	for f in range(6):
		for dir: Vector3 in [Surface.RIGHT[f],-Surface.RIGHT[f],Surface.BACK[f],-Surface.BACK[f]]:
			arena.feet=Surface.point(f,0,0)+dir*30.0
			arena.orientation=Surface.frame(Surface.UP[f],dir)
			for i in range(100):
				var old: Vector3=arena.orientation.y
				arena.walk(-arena.orientation.z*.14)
				check(old.angle_to(arena.orientation.y)<.04,"Camera discontinuity")
				check(arena.orientation.y.dot(Surface.up_at(arena.feet))>.999,"Pilot lost surface alignment")
			check(arena.orientation.y.dot(-dir)>.999,"Failed directed edge crossing from face %d" % f)
		arena.feet=Surface.point(f,0,0)
		arena.orientation=Surface.frame(Surface.UP[f],-Surface.BACK[f])
		arena.jump_height=0
		var jump := InputEventKey.new()
		jump.keycode=KEY_SPACE
		jump.pressed=true
		arena._input(jump)
		arena._physics_process(.1)
		check((arena.camera.position-arena.feet).dot(Surface.UP[f])>1.8,"Jump must follow local up")
		for i in range(60): arena._physics_process(1.0/60.0)
		check(arena.jump_height==0,"Gravity must return the pilot to the same face")
	var block: AABB=arena.obstacles[0]
	arena.feet=Surface.point(0,block.get_center().x,block.position.z-1)
	arena.orientation=Basis.IDENTITY
	var before: Vector3=arena.feet
	for i in range(50): arena.walk(Vector3.BACK*.1)
	check(arena.feet.z<block.position.z and arena.feet.z>before.z,"Buildings must block movement")
	arena.start_round()
	arena.set_physics_process(false)
	arena.pitch=0
	arena.update_camera()
	arena.cooldown=0
	arena.fire()
	check(arena.enemies[0].hp==1,"First shot should hit the sentinel on the spawn avenue")
	check(arena.muzzle_light.light_energy>0 and arena.headlamp.shadow_enabled,"Shot and aim lights")
	arena.cooldown=0
	arena.fire()
	check(arena.kills==1 and arena.ammo==16,"Second shot should eliminate the target")
	check(arena.credits==10,"Sentinel bounty")
	arena.reload()
	arena._physics_process(.50)
	check(arena.magazine.position.y<-.37 and arena.gun.rotation.z<-.6,"Magazine removal animation")
	arena.fire()
	check(arena.ammo==16,"Reload blocks fire")
	if images.size()>0: await photo(images[0]+"/reload.png")
	arena._physics_process(.7)
	check(arena.ammo==18,"Magazine recharge")
	check(is_equal_approx(arena.magazine.position.y,-.13),"Magazine seated after reload")
	arena.open_shop()
	var time_before: float=arena.elapsed
	arena._physics_process(1.0)
	check(arena.elapsed==time_before,"Shop must freeze combat")
	arena.choose_weapon(1)
	check(arena.weapon==0 and arena.credits==10 and arena.magazines[1]<0,"Insufficient credit purchase")
	if images.size()>0: await photo(images[0]+"/armory.png")
	arena.close_shop()
	var bot=arena.enemies[0]
	arena.pause_game()
	check(arena.mode=="pause","Pause")
	arena.resume_game()
	check(arena.mode=="play","Resume")
	while arena.wave==1 and not arena.enemies.is_empty():
		bot=arena.enemies[0]
		var face := Surface.district(bot.feet)
		arena.feet=Surface.project(bot.feet+Surface.BACK[face]*3.0)
		arena.orientation=Surface.frame(Surface.up_at(arena.feet),bot.feet-arena.feet)
		arena.update_camera()
		arena.ammo=18
		for shot in range(bot.hp):
			arena.cooldown=0
			arena.fire()
		if arena.enemies.has(bot):
			check(false,"Target could not be eliminated")
			break
	check(arena.mode=="play" and arena.wave==2 and arena.credits==120 and arena.kills==0,"The target kill immediately deploys wave two and retains its bounty")
	arena.open_shop()
	arena._physics_process(10.0)
	check(arena.elapsed==0 and arena.wave==2 and arena.mode=="shop","Shop pauses the newly deployed wave")
	arena.choose_weapon(1)
	check(arena.credits==40 and arena.weapon==1 and arena.ammo==36,"Buy and equip Helix")
	arena.ammo=19
	arena.choose_weapon(0)
	arena.choose_weapon(1)
	check(arena.credits==40 and arena.ammo==19,"Re-equipping preserves ammo and balance")
	arena.close_shop()
	for stage in range(2,7):
		check(arena.mode=="play" and arena.wave==stage and arena.total==6*(stage+1) and arena.enemies.size()==arena.active_target and arena.enemy_budget>arena.total,"Unlimited wave progression, extra hostiles and active cap")
		check(arena.enemies[0].hp>=stage+1,"Enemy health scales with the wave and role")
		if images.size()>0:
			await photo(images[0]+"/level%d.png" % stage)
		while arena.wave==stage and not arena.enemies.is_empty():
			bot=arena.enemies[0]
			var face:=Surface.district(bot.feet)
			arena.feet=Surface.project(bot.feet+Surface.BACK[face]*3.0)
			arena.orientation=Surface.frame(Surface.up_at(arena.feet),bot.feet-arena.feet)
			arena.update_camera()
			var shots := ceili(float(bot.hp)/float(arena.WEAPONS[arena.weapon].damage))
			arena.ammo=arena.WEAPONS[arena.weapon].mag
			for shot in range(shots):
				arena.cooldown=0
				arena.fire()
			if arena.enemies.has(bot):
				check(false,"Weapon damage must defeat level %d enemy" % stage)
				break
		if stage==2:
			arena.open_shop()
			arena.choose_weapon(2)
			check(arena.credits==20 and arena.weapon==2,"Buy and equip Arc Lance")
			arena.close_shop()
	check(arena.mode=="play" and arena.wave==7 and arena.lives==3,"Six successive target kills advanced the run without a menu or input")
	arena.start_wave(101)
	check(arena.total==612 and arena.enemies.size()==18 and arena.enemy_budget>612,"High waves stream reinforcements within budget")
	var wounded=arena.enemies[0]
	wounded.hp-=2
	var remaining_hp: int=wounded.hp
	arena.protection=0
	arena.health=1
	wounded.feet=arena.feet-arena.orientation.z*4.0
	wounded.aim_time=.01
	wounded.aim_point=arena.camera.position
	var funds: int=arena.credits
	arena.tick_enemy(wounded,.02)
	arena.primary_action()
	check(arena.lives==2 and arena.wave==101 and arena.enemies.has(wounded) and wounded.hp==remaining_hp,"Respawn preserves surviving enemies")
	check(arena.weapon==2 and arena.credits==funds,"Respawn preserves the armory")
	arena.start_round()
	check(arena.kills==0 and arena.health==100 and arena.enemies.size()==15,"Replay reset")
	var attacker=arena.enemies[0]
	attacker.feet=arena.feet-arena.orientation.z*4.0
	for remaining in [2,1,0]:
		arena.protection=0
		attacker.feet=arena.feet-arena.orientation.z*4.0
		arena.health=arena.enemy_damage(attacker)
		attacker.aim_time=.01
		attacker.aim_point=arena.camera.position
		arena.tick_enemy(attacker,.02)
		check(arena.lives==remaining,"One life per defeat")
		if remaining:
			check(arena.mode=="respawn" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"Death screen waits with the pointer available")
			var death_position: Vector3=arena.feet
			var death_elapsed: float=arena.elapsed
			var attacker_position: Vector3=attacker.feet
			arena._physics_process(60.0)
			check(arena.mode=="respawn" and arena.health==0 and arena.lives==remaining and arena.feet==death_position and arena.elapsed==death_elapsed and attacker.feet==attacker_position,"Waiting after death preserves the paused run without respawning")
			physical(KEY_ENTER,true)
			physical(KEY_ENTER,false)
			check(arena.mode=="play" and arena.health==100 and arena.protection>0 and arena.wave==1,"Return safely to current wave")
	check(arena.mode=="lost","Only the last life ends a run")
	arena.primary_action()
	check(arena.mode=="play" and arena.wave==1 and arena.health==100 and arena.lives==3,"Fresh survival run")
	check_movement_audio()
	check_chase()
	await check_stock_and_supplies(images)
	await check_sword(images)
	check_weapon_cycle()
	await check_combat_polish(images)
	check_enemy_weapon_progression()
	arena.atmosphere.stop()
	await create_timer(.85).timeout
	arena.queue_free()
	await process_frame
	await process_frame
	print("Arena checks finished with %d failure(s)." % failures)
	quit(1 if failures else 0)
