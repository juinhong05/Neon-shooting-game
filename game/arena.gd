extends Node3D

const Surface = preload("res://game/surface.gd")
const Interface = preload("res://game/interface.gd")
const BOT = preload("res://generated/sentinel.tscn")
const SABRE = preload("res://generated/sabre.tscn")
const SWISH = preload("res://generated/swish.wav")
const SWING_DURATION := .60
const STRIKE_TIME := .24
const SWORD_REACH := 2.5
const SWORD_DAMAGE := 4
const SWORD_SLOT := -1
const Routes = preload("res://game/street_routes.gd")
const SUPPLY_MODELS := [preload("res://generated/medkit.tscn"),preload("res://generated/ammo_cache.tscn")]
const WEAPONS := [
	{"name":"Pulse Carbine","model":preload("res://generated/carbine.tscn"),"price":0,"mag":18,"damage":1,"interval":0.15,"reload":1.1,"color":"70f8d5","pitch":1.0},
	{"name":"Helix SMG","model":preload("res://generated/helix.tscn"),"price":80,"mag":36,"damage":1,"interval":0.075,"reload":1.25,"color":"b6a0ff","pitch":1.36},
	{"name":"Arc Lance","model":preload("res://generated/lance.tscn"),"price":200,"mag":8,"damage":4,"interval":0.42,"reload":1.55,"color":"ffc76e","pitch":0.71},
	{"name":"Kestrel Pistol","model":preload("res://generated/kestrel.tscn"),"price":40,"mag":12,"damage":2,"interval":0.30,"reload":0.86,"color":"ff967c","pitch":1.13},
	{"name":"Breach Shotgun","model":preload("res://generated/breach.tscn"),"price":140,"mag":6,"damage":1,"pellets":6,"range":26.0,"interval":0.73,"reload":1.48,"color":"ffbc77","pitch":0.59},
	{"name":"Bastion LMG","model":preload("res://generated/bastion.tscn"),"price":300,"mag":48,"damage":2,"interval":0.12,"reload":2.0,"color":"c4ef99","pitch":0.87}
]
const SHOT = preload("res://generated/shot.wav")
const HIT = preload("res://generated/hit.wav")
const DOWN = preload("res://generated/down.wav")
const HURT = preload("res://generated/hurt.wav")
const CLEAR = preload("res://generated/clear.wav")
const STARTING_LIVES := 3
const ACTIVE_LIMIT := 18
const LANES := [Vector2(0,12), Vector2(16,22), Vector2(-16,-17), Vector2(0,-26), Vector2(16,-9)]
const MAGAZINES_PER_WEAPON := 4
const JUMP = preload("res://generated/jump.wav")
const LAND = preload("res://generated/land.wav")
const LATCH = preload("res://generated/latch.wav")
const RACK = preload("res://generated/rack.wav")
const RECORD_PATH := "user://custom_pulse.wav"

class Sentinel:
	var body: Node3D
	var feet: Vector3
	var heading: Vector3
	var cooldown: float
	var age: float
	var hp := 2
	var alerted := false
	var aim_time := 0.0
	var aim_point := Vector3.ZERO
	var waypoint := -1

var mode := "menu"
var camera := Camera3D.new()
var gun: Node3D
var sword: Node3D
var swing_left := 0.0
var magazine: Node3D
var hand: Node3D
var bolt: Node3D
var weapon := 0
var magazines: Array[int] = []
var reserves: Array[int] = []
var enemy_budget := 0
var active_target := 0
var routes := Routes.new()
var supply_nodes: Array[Node3D] = []
var supply_timers := PackedFloat32Array()
var pickup_notice := ""
var notice_time := 0.0
var credits := 0
var wave := 1
var lives := STARTING_LIVES
var spawned := 0
var run_kills := 0
var respawn_time := 0.0
var protection := 0.0
var window_unfocused := false
var total := 12
var shop_return := "menu"
var shop_note := ""
var ui: Control
var feet := Vector3.ZERO
var orientation := Basis.IDENTITY
var pitch := 0.0
var enemies: Array[Sentinel] = []
var obstacles: Array[AABB] = []
var health := 100
var ammo: int:
	get: return magazines[weapon]
	set(value): magazines[weapon]=value
var kills := 0
var elapsed := 0.0
var reload_time := 0.0
var cooldown := 0.0
var hit_flash := 0.0
var hurt_flash := 0.0
var recoil := 0.0
var foot_phase := 0.0
var stride_distance := 0.0
var left_foot := false
var steps: Array[AudioStreamWAV] = []
var atmospheres: Array[AudioStreamWAV] = []
var atmosphere := AudioStreamPlayer.new()
var audible_face := -1
var jump_height := 0.0
var jump_speed := 0.0
var intro_time := 0.0
var current_face := 0
var face_banner := 0.0
var tracker: Sentinel
var record_player: AudioStreamPlayer
var record_effect: AudioEffectRecord
var record_time := 0.0
var record_note := ""
var custom_shot: AudioStreamWAV
var headlamp := SpotLight3D.new()
var muzzle_light := OmniLight3D.new()
var patrol_beam := SpotLight3D.new()
var showcase: Sentinel
var districts: Array[Node3D] = []
var previous_light_normal := Vector3.ZERO

func _ready() -> void:
	reset_ammunition()
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/lots.json"))
	for lot: Array in data:
		var f := int(lot[0])
		var center: Vector3 = Surface.point(f,lot[1],lot[2]) + Surface.UP[f] * (float(lot[5])*.5+.18)
		var size: Vector3 = Surface.RIGHT[f].abs()*(lot[3]+.24) + Surface.BACK[f].abs()*(lot[4]+.24) + Surface.UP[f].abs()*(lot[5]+.5)
		obstacles.append(AABB(center-size*.5,size))
	add_child(camera)
	camera.near = .045
	camera.far = 180
	camera.fov = 80
	for f in range(6):
		districts.append(get_node("DistrictLight%d" % f))
		steps.append(load("res://generated/step_%d.wav" % f))
		var air: AudioStreamWAV = load("res://generated/air_%d.wav" % f)
		air.loop_mode=AudioStreamWAV.LOOP_FORWARD
		air.loop_end=roundi(air.get_length()*air.mix_rate)
		atmospheres.append(air)
	add_child(atmosphere)
	atmosphere.volume_db=-17
	sword=SABRE.instantiate()
	camera.add_child(sword)
	sword.hide()
	mount_weapon(0)
	gun.visible=false
	headlamp.position=Vector3(-.17,-.11,-.32)
	headlamp.light_color=Color("#d6e8ff")
	headlamp.spot_range=26
	headlamp.spot_angle=38
	headlamp.spot_angle_attenuation=1.0
	headlamp.shadow_enabled=true
	camera.add_child(headlamp)
	headlamp.visible=false
	muzzle_light.omni_range=9
	muzzle_light.light_energy=0
	add_child(muzzle_light)
	patrol_beam.light_color=Color("#fff0d6")
	patrol_beam.light_energy=5.0
	patrol_beam.spot_range=22
	patrol_beam.spot_angle=36
	patrol_beam.shadow_enabled=true
	add_child(patrol_beam)
	showcase=Sentinel.new()
	showcase.body=BOT.instantiate()
	add_child(showcase.body)
	ui = Interface.new()
	ui.arena = self
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if FileAccess.file_exists(RECORD_PATH):
		custom_shot = AudioStreamWAV.load_from_file(RECORD_PATH)
	update_district_atmosphere(Vector3.UP)
	title_camera(0.0)

func update_district_atmosphere(up: Vector3) -> void:
	if up.is_equal_approx(previous_light_normal): return
	previous_light_normal=up
	# Squared components sum to one, including on rounded edges and corners.
	var fog := Color(0,0,0,1)
	var density := 0.0
	var helmet := 0.0
	for f in range(districts.size()):
		var weight := maxf(0.0,up.dot(Surface.UP[f]))
		if weight==0: continue
		weight*=weight
		var tint: Color=districts[f].get_meta("fog_color")
		fog+=tint*weight
		density+=float(districts[f].get_meta("fog_density"))*weight
		helmet+=float(districts[f].get_meta("helmet_energy"))*weight
	fog.a=1
	var environment: Environment=$Night.environment
	environment.fog_light_color=fog
	environment.fog_density=density
	headlamp.light_energy=helmet

func title_camera(delta: float) -> void:
	intro_time += delta
	camera.position = Vector3(-1.55+sin(intro_time*.10)*.18,-35.53,21.83)
	camera.look_at(Vector3(-.04,-35.86,18.3),Vector3.UP)
	showcase.feet=Surface.point(0,1.1,19.15)
	showcase.heading=Vector3(-.26+sin(intro_time*.36)*.10,0,.96).normalized()
	showcase.age=intro_time
	pose(showcase)
	aim_patrol_light(showcase.feet,Vector3.UP,Vector3.RIGHT,delta)

func aim_patrol_light(target: Vector3, up: Vector3, right: Vector3, dt: float) -> void:
	# Use the nearest street fixture on this face. Its beam tracks the moving suit.
	var f := Surface.district(target)
	patrol_beam.light_color=districts[f].get_meta("lamp_color")
	var lx := target.dot(Surface.RIGHT[f])
	var lz := target.dot(Surface.BACK[f])
	var px := clampf(roundf((lx-4.7+8)/16)*16-8+4.7,-19.3,28.7)
	var pz := clampf(roundf((lz+5.6+8)/16)*16-8-5.6,-29.6,18.4)
	var mount: Vector3=Surface.point(f,px,pz)+Surface.UP[f]*3.48
	var switching:=patrol_beam.position.distance_squared_to(mount)>.1
	patrol_beam.position=mount
	var to := target+up*1.05-patrol_beam.position
	var aim:=Basis.looking_at(to,right if absf(to.normalized().dot(up))>.96 else up)
	patrol_beam.basis=aim if switching else patrol_beam.basis.slerp(aim,1.0-exp(-11*dt))
	patrol_beam.light_energy=2.8 if switching else move_toward(patrol_beam.light_energy,5,dt*8)

func _exit_tree() -> void:
	atmosphere.stop()
	atmosphere.stream=null
	if record_player!=null:
		record_effect.set_recording_active(false)
		record_player.stop()
		AudioServer.remove_bus(AudioServer.get_bus_index("Pulse capture"))

func start_round() -> void:
	lives=STARTING_LIVES
	run_kills=0
	credits=0
	reset_ammunition()
	sword.hide()
	swing_left=0
	mount_weapon(0)
	finish_record()
	for e in enemies:
		e.body.hide()
		e.body.queue_free()
	enemies.clear()
	current_face=0
	feet = Surface.point(current_face,0,23)
	orientation = Surface.frame(Surface.UP[current_face],-Surface.BACK[current_face])
	pitch = 0
	reload_time = 0
	cooldown = .2
	hit_flash = 0
	hurt_flash = 0
	recoil = 0
	jump_height = 0
	jump_speed = 0
	face_banner = 2
	stride_distance=0
	foot_phase=0
	protection=2.0
	showcase.body.visible=false
	headlamp.visible=true
	mode = "play"
	gun.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	reset_supplies()
	start_wave(1)

func reset_ammunition() -> void:
	magazines.resize(WEAPONS.size())
	magazines.fill(-1)
	reserves.resize(WEAPONS.size())
	reserves.fill(0)
	issue_weapon(0)

func issue_weapon(id: int) -> void:
	magazines[id]=WEAPONS[id].mag
	reserves[id]=(MAGAZINES_PER_WEAPON-1)*magazines[id]

func start_wave(number: int) -> void:
	# Reinforce the existing fight. Both the pilot and surviving enemies stay put.
	var added_health := maxi(0,number-wave)
	wave=number
	total=6*(wave+1)
	enemy_budget=total+6+3*wave
	active_target=mini(ACTIVE_LIMIT,12+3*wave)
	spawned=enemies.size()
	for e in enemies:
		e.hp+=added_health
	kills=0
	elapsed=0
	health=100
	face_banner=2
	protection=2
	routes.track(feet,blocked)
	while enemies.size()<active_target:
		spawn_enemy()
	find_contact()
	update_camera()

func spawn_enemy() -> void:
	var f := spawned%6
	var lane := int(spawned/6)%LANES.size()
	var best := -1.0
	var spawn := Vector3.ZERO
	for j in range(LANES.size()):
		var p: Vector2=LANES[(lane+j)%LANES.size()]
		var at := Surface.point(f,p.x,p.y)
		var space := minf(10.0,at.distance_to(feet))
		for other in enemies:
			space=minf(space,other.feet.distance_to(at))
		if space>best:
			best=space
			spawn=at
		if space>=10: break
	var e := Sentinel.new()
	e.body=BOT.instantiate()
	add_child(e.body)
	e.feet=spawn
	e.heading=Surface.BACK[f]*(1 if lane%2==0 else -1)
	e.hp=wave+1
	e.cooldown=2+.3*f
	e.age=f*2.1+lane
	enemies.append(e)
	spawned+=1
	pose(e)

func respawn() -> void:
	var clearance := -1.0
	for f in range(6):
		var p:=Surface.point(f,0,23)
		var nearest:=INF
		for e in enemies: nearest=minf(nearest,p.distance_squared_to(e.feet))
		if nearest>clearance:
			clearance=nearest
			feet=p
			current_face=f
	orientation=Surface.frame(Surface.UP[current_face],-Surface.BACK[current_face])
	pitch=0
	health=100
	protection=3
	jump_height=0
	jump_speed=0
	reload_time=0
	swing_left=0
	hurt_flash=0
	recoil=0
	stride_distance=0
	face_banner=1.5
	cooldown=.25
	mode="play"
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_camera()
	find_contact()
	if ammo==0: reload()

func pause_game() -> void:
	mode = "pause"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume_game() -> void:
	finish_record()
	mode = "play"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func primary_action() -> void:
	match mode:
		"menu","lost": start_round()
		"respawn": respawn()
		"pause": resume_game()
		"shop": close_shop()

func mount_weapon(id: int) -> void:
	if is_instance_valid(gun):
		gun.visible=false
		gun.queue_free()
	weapon=id
	gun=WEAPONS[id].model.instantiate()
	camera.add_child(gun)
	gun.scale=Vector3.ONE*.66
	magazine=gun.get_node("Magazine")
	hand=gun.get_node("SupportHand")
	bolt=gun.get_node("Bolt")
	reload_time=0
	recoil=0

func cycle_weapon(direction: int) -> void:
	var slots: Array[int]=[SWORD_SLOT]
	for id in range(magazines.size()):
		if magazines[id]>=0: slots.append(id)
	var current := SWORD_SLOT if sword.visible else weapon
	var next := wrapi(slots.find(current)+direction,0,slots.size())
	equip_slot(slots[next])

func equip_slot(id: int) -> void:
	if id!=SWORD_SLOT and id!=weapon:
		mount_weapon(id)
	sword.visible=id==SWORD_SLOT
	gun.visible=not sword.visible
	swing_left=0
	reload_time=0
	cooldown=maxf(cooldown,.15)
	if gun.visible and ammo==0: reload()
	update_camera()

func open_shop() -> void:
	if mode not in ["play","pause","menu"]: return
	finish_record()
	shop_return=mode
	shop_note=""
	mode="shop"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func close_shop() -> void:
	mode=shop_return
	if mode=="play":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		cooldown=maxf(cooldown,.22)

func choose_weapon(id: int) -> void:
	if mode!="shop" or id<0 or id>=WEAPONS.size(): return
	var item: Dictionary=WEAPONS[id]
	if magazines[id]<0:
		if credits<int(item.price):
			shop_note="Earn %d more credits to buy %s." % [int(item.price)-credits,item.name]
			return
		credits-=int(item.price)
		issue_weapon(id)
	if id!=weapon or sword.visible:
		equip_slot(id)
	shop_note="%s equipped." % item.name
	gun.visible=shop_return!="menu"

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		window_unfocused=true
		if mode=="play": pause_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		window_unfocused=false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if mode == "play": pause_game()
				elif mode == "pause": resume_game()
				elif mode == "shop": close_shop()
			KEY_ENTER, KEY_KP_ENTER:
				primary_action()
			KEY_B:
				if mode=="shop": close_shop()
				else: open_shop()
			KEY_R:
				if mode == "play": reload()
			KEY_Q:
				if mode == "play": cycle_weapon(1)
			KEY_SPACE:
				if mode == "play" and jump_height==0 and jump_speed<=0:
					jump_speed=6.0
					sound(JUMP,-9)
	if event is InputEventMouseButton and event.pressed and mode=="play":
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: cycle_weapon(-1)
			MOUSE_BUTTON_WHEEL_DOWN: cycle_weapon(1)
			MOUSE_BUTTON_LEFT:
				if sword.visible: fire()
	if event is InputEventMouseMotion and mode=="play":
		orientation = orientation.rotated(orientation.y,-event.relative.x*.0021).orthonormalized()
		pitch = clampf(pitch-event.relative.y*.0021,-1.45,1.45)
		update_camera()

func _physics_process(dt: float) -> void:
	ui.queue_redraw()
	if record_player != null:
		record_time += dt
		if record_time >= 1.5: finish_record()
	if mode=="menu":
		title_camera(dt)
	if mode=="play" and audible_face!=current_face:
		audible_face=current_face
		atmosphere.stream=atmospheres[current_face]
		atmosphere.play()
	atmosphere.stream_paused=mode!="play"
	if mode=="respawn":
		if window_unfocused: return
		respawn_time=maxf(0,respawn_time-dt)
		if respawn_time==0: respawn()
		return
	if mode!="play": return
	notice_time=maxf(0,notice_time-dt)
	protection=maxf(0,protection-dt)
	muzzle_light.light_energy=move_toward(muzzle_light.light_energy,0,dt*60)
	elapsed += dt
	cooldown = maxf(0,cooldown-dt)
	recoil = move_toward(recoil,0,dt*7)
	hit_flash = move_toward(hit_flash,0,dt)
	hurt_flash = move_toward(hurt_flash,0,dt)
	face_banner = maxf(0,face_banner-dt)
	if reload_time>0:
		var previous := reload_time
		reload_time=maxf(0,reload_time-dt)
		var seat: float=WEAPONS[weapon].reload*.24
		if previous>seat and reload_time<=seat: sound(RACK,-11)
		if reload_time==0:
			var rounds := mini(int(WEAPONS[weapon].mag)-ammo,reserves[weapon])
			ammo+=rounds
			reserves[weapon]-=rounds
	var motion := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
	var speed := 10.6 if Input.is_physical_key_pressed(KEY_SHIFT) else 6.9
	if motion != Vector2.ZERO:
		var previous := feet
		# Splitting the tangent axes lets the pilot slide along building walls.
		walk(orientation.x*motion.x*speed*dt)
		walk(orientation.z*motion.y*speed*dt)
		var travelled := previous.distance_to(feet)
		foot_phase += travelled*1.8
		if jump_height==0 and jump_speed<=0:
			stride_distance+=travelled
			if stride_distance>= (2.60 if speed>7 else 2.25):
				stride_distance=0
				left_foot=not left_foot
				sound(steps[current_face],-8 if speed>7 else -12,1.05 if left_foot else .96)
	if jump_speed>0 or jump_height>0:
		jump_speed -= 18.0*dt
		jump_height = maxf(0,jump_height+jump_speed*dt)
		if jump_height==0:
			jump_speed=0
			stride_distance=0
			sound(LAND,-8)
			sound(steps[current_face],-11)
	var previous_swing := swing_left
	swing_left=maxf(0,swing_left-dt)
	update_camera()
	tick_supplies(dt)
	routes.track(feet,blocked)
	if previous_swing>SWING_DURATION-STRIKE_TIME and swing_left<=SWING_DURATION-STRIKE_TIME:
		strike_sword()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): fire()
	for e in enemies:
		tick_enemy(e,dt)
		if mode != "play": break
	find_contact()
	if tracker:
		aim_patrol_light(tracker.feet,Surface.up_at(tracker.feet),tracker.body.basis.x,dt)

func walk(step: Vector3) -> void:
	var next := Surface.project(feet+step)
	for solid in obstacles:
		if solid.grow(.33).has_point(next+Surface.up_at(next)*.85): return
	var new_up := Surface.up_at(next)
	orientation = (Basis(Quaternion(orientation.y,new_up))*orientation).orthonormalized()
	feet = next
	var f := Surface.district(feet)
	if f != current_face:
		current_face = f
		face_banner = 1.9

func update_camera() -> void:
	update_district_atmosphere(orientation.y)
	camera.global_transform = Transform3D(orientation.rotated(orientation.x,pitch),feet+orientation.y*(1.52+jump_height))
	if sword.visible:
		var phase := 1.0-swing_left/SWING_DURATION
		var wind := smoothstep(0,.18,phase)*(1.0-smoothstep(.18,.48,phase))
		var cut := smoothstep(.18,.52,phase)*(1.0-smoothstep(.56,1,phase))
		sword.position=Vector3(.27+.07*wind-.43*cut,-.25+cos(foot_phase)*.007+.06*wind-.05*cut,-.47-.15*cut)
		sword.rotation=Vector3(-.61-.38*cut,.25-.15*wind+.65*cut,-.18-.70*wind+1.50*cut)
		return
	var progress := 1.0-reload_time/float(WEAPONS[weapon].reload)
	var tilt := smoothstep(0,.18,progress)*(1.0-smoothstep(.74,1,progress))
	var draw_mag := smoothstep(.16,.42,progress)*(1.0-smoothstep(.52,.76,progress))
	var rack := sin(PI*clampf((progress-.72)/.19,0,1))
	gun.position = Vector3(.235+sin(foot_phase)*.007-.085*tilt,-.20+cos(foot_phase*2)*.004+.07*tilt,-.40+recoil*.07-.065*tilt)
	gun.rotation = Vector3(recoil*.09+.32*tilt,-.035-.22*tilt,-.055-.91*tilt)
	magazine.position=Vector3(-.09*draw_mag,-.13-.31*draw_mag,-.075+.06*draw_mag)
	hand.position=magazine.position+Vector3(-.078,-.023,.001)
	bolt.position.z=-.045+.12*rack

func blocked(start: Vector3, stop: Vector3) -> bool:
	for solid in obstacles:
		if solid.intersects_segment(start,stop) != null: return true
	return false

func reset_supplies() -> void:
	for supply in supply_nodes:
		supply.hide()
		supply.queue_free()
	supply_nodes.clear()
	supply_timers.resize(12)
	supply_timers.fill(0)
	notice_time=0
	for slot in range(12):
		var kind := slot%2
		var supply: Node3D=SUPPLY_MODELS[kind].instantiate()
		add_child(supply)
		supply_nodes.append(supply)
		var label := Label3D.new()
		label.text="FIRST AID" if kind==0 else "AMMO"
		label.modulate=Color("#beff9d") if kind==0 else Color("#ffd486")
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size=.008
		label.font_size=25
		label.position.y=.94
		supply.add_child(label)
		place_supply(slot)

func place_supply(slot: int) -> void:
	var face := floori(slot/2.0)
	var peer := slot-1 if slot%2 else slot+1
	var at: Vector3
	for attempt in range(32):
		var lane := float(randi_range(-1,1)*16)
		var along := randf_range(-28,28)
		at=Surface.point(face,lane,along) if randf()<.5 else Surface.point(face,along,lane)
		if peer<supply_nodes.size() and at.distance_to(supply_nodes[peer].position)<3: continue
		if at.distance_to(feet)>3: break
	var supply := supply_nodes[slot]
	supply.transform=Transform3D(Surface.frame(Surface.UP[face],-Surface.BACK[face]),at+Surface.UP[face]*.08)
	supply.show()

func tick_supplies(dt: float) -> void:
	for slot in range(supply_nodes.size()):
		var supply := supply_nodes[slot]
		if not supply.visible:
			supply_timers[slot]-=dt
			if supply_timers[slot]<=0: place_supply(slot)
			continue
		if supply.position.distance_squared_to(feet+orientation.y*jump_height)>2.25: continue
		if slot%2==0:
			if health==100: continue
			var healed := mini(35,100-health)
			health+=healed
			pickup_notice="+%d HEALTH" % healed
		else:
			var capacity := int(WEAPONS[weapon].mag)
			var rounds := mini(capacity,capacity*MAGAZINES_PER_WEAPON-ammo-reserves[weapon])
			if rounds<=0: continue
			reserves[weapon]+=rounds
			pickup_notice="+%d AMMO  /  %s" % [rounds,WEAPONS[weapon].name]
			if ammo==0: reload()
		supply.hide()
		supply_timers[slot]=randf_range(16,24)
		notice_time=2
		sound(LATCH,-11)

func reload() -> void:
	if sword.visible: return
	if ammo<WEAPONS[weapon].mag and reserves[weapon]>0 and reload_time<=0:
		reload_time=WEAPONS[weapon].reload
		sound(LATCH,-10)

func fire() -> void:
	if cooldown>0 or reload_time>0: return
	if sword.visible:
		swing_left=SWING_DURATION
		cooldown=SWING_DURATION
		sound(SWISH,-7)
		return
	if ammo==0:
		reload()
		return
	ammo -= 1
	var item: Dictionary=WEAPONS[weapon]
	cooldown=item.interval
	recoil=1
	muzzle_light.position=gun.get_node("Emitter").global_position
	muzzle_light.light_color=Color(item.color)
	muzzle_light.light_energy=6.0
	sound(custom_shot if custom_shot!=null else SHOT,-8,item.pitch)
	var direction := -camera.global_basis.z
	var pellets := int(item.get("pellets",1))
	for i in range(pellets):
		var ray := direction
		if i>0:
			var angle := TAU*(i-1)/(pellets-1)
			ray=(direction+.053*(camera.global_basis.x*cos(angle)+camera.global_basis.y*sin(angle))).normalized()
		fire_ray(item,ray)
		if kills==total: break
	if ammo==0: reload()
	check_wave_target()

func strike_sword() -> void:
	var target: Sentinel
	var nearest := SWORD_REACH
	var origin := camera.global_position
	var forward := -camera.global_basis.z
	for enemy in enemies:
		var chest := enemy.feet+Surface.up_at(enemy.feet)*1.15
		var offset := chest-origin
		var distance := offset.length()
		if distance>nearest or forward.dot(offset.normalized())<cos(deg_to_rad(52)): continue
		if blocked(origin,chest): continue
		target=enemy
		nearest=distance
	if target:
		damage_enemy(target,SWORD_DAMAGE)
		check_wave_target()

func check_wave_target() -> void:
	if kills==total:
		sound(CLEAR,-6)
		start_wave(wave+1)

func fire_ray(item: Dictionary,direction: Vector3) -> void:
	var origin := camera.global_position
	var length := float(item.get("range",110.0))
	for solid in obstacles:
		var contact: Variant = solid.intersects_segment(origin,origin+direction*length)
		if contact!=null: length=minf(length,origin.distance_to(contact))
	var target: Sentinel
	for e in enemies:
		var up := Surface.up_at(e.feet)
		for height in [.65,1.35]:
			var offset: Vector3 = e.feet+up*height-origin
			var along := direction.dot(offset)
			var radial := offset.length_squared()-along*along
			if along<0 or radial>.50: continue
			var entry := along-sqrt(maxf(0,.50-radial))
			if entry>0 and entry<length:
				target=e
				length=entry
	var end := origin+direction*length
	beam(gun.get_node("Emitter").global_position,end,Color(item.color),.042 if weapon!=2 else .09,.065)
	if target:
		damage_enemy(target,int(item.damage))

func damage_enemy(target: Sentinel, amount: int) -> void:
	hit_flash=.21
	target.hp-=amount
	target.alerted=true
	if target.hp>0:
		sound(HIT,-11)
		return
	sound(DOWN,-10)
	enemies.erase(target)
	target.body.queue_free()
	kills+=1
	run_kills+=1
	credits+=10
	if kills<total and spawned<enemy_budget:
		spawn_enemy()

func pose(e: Sentinel) -> void:
	var up := Surface.up_at(e.feet)
	var facing := e.heading
	if e.alerted:
		var toward := (camera.position-e.feet).slide(up)
		if toward.length_squared()>.01: facing=toward.normalized()
	e.body.transform = Transform3D(Surface.frame(up,facing),e.feet+up*.03)
	e.body.get_node("Spine/ScannerGlow").light_energy=.29+2.6*clampf(e.aim_time/.36,0,1)
	var cycle := e.age*(1.7 if e==showcase else 5.0)
	e.body.get_node("Spine").rotation=Vector3(.035,cos(cycle)*.068,sin(cycle)*.032)
	for side in ["Left","Right"]:
		var stride := sin(cycle) if side=="Left" else -sin(cycle)
		if e==showcase: stride*=.12
		var hip: Node3D=e.body.get_node(side+"Hip")
		hip.rotation.x=stride*.38
		hip.get_node("Knee").rotation.x=-maxf(0,stride)*.52
		var arm: Node3D=e.body.get_node("Spine/"+side+"Arm")
		arm.rotation.x=(.86 if side=="Right" else .97)+.075*stride
		arm.rotation.z=-.45 if side=="Right" else .55
		arm.get_node("Elbow").rotation.x=.57 if side=="Right" else .74

func tick_enemy(e: Sentinel, dt: float) -> void:
	e.age += dt
	var up := Surface.up_at(e.feet)
	var eye := e.feet + up*1.45
	var dist := eye.distance_to(camera.position)
	e.alerted = dist<26 and not blocked(eye,camera.position)
	var aim_for := feet
	var direct := up.dot(orientation.y)>.985 and not blocked(eye,feet+orientation.y)
	if direct:
		e.waypoint=-1
	elif routes.goal>=0:
		if e.waypoint<0: e.waypoint=routes.anchor(e.feet,blocked)
		if e.waypoint>=0:
			if e.feet.distance_squared_to(routes.points[e.waypoint])<.18:
				if e.waypoint!=routes.goal:
					e.waypoint=routes.next_hop[e.waypoint]
				else:
					direct=true
			if not direct: aim_for=routes.points[e.waypoint]
	var towards := (aim_for-e.feet).slide(up)
	if towards.length_squared()>.015 and (not direct or dist>6.5):
		var travel := towards.normalized()
		# Leave room for other attackers when breaking off the street network.
		if direct:
			for other in enemies:
				var away := (e.feet-other.feet).slide(up)
				if away.length_squared()>.001 and away.length_squared()<1.44:
					travel+=away.normalized()*(1.2-away.length())*.8
		var speed := 3.3*(1.0+minf(.10*(wave-1),1.6))
		var next := Surface.project(e.feet+travel.normalized()*minf(towards.length(),dt*speed))
		var new_up := Surface.up_at(next)
		if not blocked(e.feet+up*.9,next+new_up*.9):
			e.heading=(Quaternion(up,new_up)*travel.normalized()).normalized()
			e.feet=next
		else:
			e.waypoint=-1
	pose(e)
	e.cooldown -= dt
	if e.aim_time>0:
		e.aim_time=maxf(0,e.aim_time-dt)
		if protection<=0 and e.aim_time==0 and camera.position.distance_to(e.aim_point)<1.15 and not blocked(eye,camera.position):
			health=maxi(0,health-10-2*(wave-1))
			hurt_flash=.30
			sound(HURT,-10)
			if health==0:
				lives-=1
				mode="respawn" if lives>0 else "lost"
				respawn_time=2
				muzzle_light.light_energy=0
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	elif e.alerted and e.cooldown<=0:
		# Telegraph a locked aim point. Moving during the flash evades the shot.
		e.cooldown = maxf(.85,2.65-.18*(wave-1))
		e.aim_point=camera.position
		e.aim_time=.36
		beam(e.body.get_node("Spine/Rifle/Muzzle").global_position,e.aim_point,Color("#ff775c"),.025,.32)

func find_contact() -> void:
	tracker = null
	var shortest := INF
	for e in enemies:
		var dist := e.feet.distance_squared_to(feet)
		if dist<shortest:
			shortest=dist
			tracker=e

func beam(a: Vector3,b: Vector3,color: Color,width: float,life: float) -> void:
	if a.distance_squared_to(b)<.001: return
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size=Vector3(width,width,a.distance_to(b))
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=color
	mesh.material=mat
	node.mesh=mesh
	add_child(node)
	node.position=(a+b)*.5
	var dir := (b-a).normalized()
	node.look_at(b,Vector3.RIGHT if absf(dir.y)>.98 else Vector3.UP)
	get_tree().create_timer(life).timeout.connect(node.queue_free)

func sound(stream: AudioStream, volume: float, speed: float=1.0) -> void:
	var audio := AudioStreamPlayer.new()
	audio.stream=stream
	audio.volume_db=volume
	audio.pitch_scale=speed
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func toggle_record() -> void:
	if record_player!=null:
		finish_record()
		return
	if AudioServer.get_input_device_list().is_empty():
		record_note="No microphone available"
		return
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"Pulse capture")
	AudioServer.set_bus_mute(bus,true)
	record_effect = AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus,record_effect)
	record_player = AudioStreamPlayer.new()
	record_player.bus="Pulse capture"
	record_player.stream=AudioStreamMicrophone.new()
	add_child(record_player)
	record_time=0
	record_player.play()
	record_effect.set_recording_active(true)
	record_note="Recording…"

func finish_record() -> void:
	if record_player==null: return
	record_effect.set_recording_active(false)
	var clip := record_effect.get_recording()
	record_player.stop()
	record_player.queue_free()
	record_player=null
	AudioServer.remove_bus(AudioServer.get_bus_index("Pulse capture"))
	record_note="No audio captured"
	if clip==null or clip.data.size()<1000: return
	# Ignore a silent or disconnected input and retain the previous usable clip.
	var samples := clip.data
	var peak := 0
	for i in range(0,samples.size()-1,2):
		peak=maxi(peak,absi(samples.decode_s16(i)))
	if peak<64: return
	custom_shot=clip
	record_note="Recorded pulse ready"
	if clip.save_to_wav(RECORD_PATH)!=OK: record_note="Pulse ready for this session"
	sound(clip,-8)
