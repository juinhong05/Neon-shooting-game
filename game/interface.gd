extends Control

const Surface = preload("res://game/surface.gd")
const PAPER := Color("#f2f1e9")
const MUTED := Color("#a1b0bf")
const MINT := Color("#70f8d5")
const ORANGE := Color("#ff8767")
const INK := Color("#101b26")
var arena
var display := SystemFont.new()
var mono := SystemFont.new()
var buttons := {}
var factor := 1.0
var width := 1280.0
var height := 720.0
var profiles: Array = []

func _ready() -> void:
	display.font_names = PackedStringArray(["Bahnschrift","DejaVu Sans","Arial"])
	display.font_weight = 700
	mono.font_names = PackedStringArray(["Consolas","DejaVu Sans Mono","Courier New"])
	mouse_filter = Control.MOUSE_FILTER_PASS
	for weapon: Dictionary in arena.WEAPONS:
		var model: Node3D=weapon.model.instantiate()
		var pieces := []
		for part: MeshInstance3D in model.get_children():
			var color: Color=part.material_override.albedo_color
			pieces.append([Rect2(Vector2(part.position.z-part.scale.z*.5,-part.position.y-part.scale.y*.5),Vector2(part.scale.z,part.scale.y)),color])
		profiles.append(pieces)
		model.free()

func word(p: Vector2, s: String, px: int, c: Color = PAPER, technical := false) -> void:
	draw_string(mono if technical else display,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func line(a: Vector2,b: Vector2,c: Color,weight := 1.0) -> void:
	draw_line(a,b,c,weight,true)

func logo(p: Vector2, r: float, c: Color) -> void:
	var top := p+Vector2(0,-r)
	var ul := p+Vector2(-.87*r,-.5*r)
	var ur := p+Vector2(.87*r,-.5*r)
	var dl := p+Vector2(-.87*r,.5*r)
	var dr := p+Vector2(.87*r,.5*r)
	var bottom := p+Vector2(0,r)
	draw_polyline(PackedVector2Array([top,ur,dr,bottom,dl,ul,top]),c,2,true)
	for pt in [ul,ur,bottom]: line(p,pt,c,2)

func button(id: String, rect: Rect2, caption: String, primary: bool) -> void:
	buttons[id]=rect
	var hover := rect.has_point(get_local_mouse_position()/factor)
	if primary:
		draw_rect(rect,PAPER if hover else MINT)
		word(rect.position+Vector2(18,rect.size.y*.5+6),caption,19,INK)
		var right := rect.end-Vector2(22,rect.size.y*.5)
		line(right-Vector2(13,0),right,INK,2)
		line(right-Vector2(6,6),right,INK,2)
		line(right-Vector2(6,-6),right,INK,2)
	else:
		draw_rect(rect,Color("#1e303d"))
		draw_rect(rect,MINT if hover else Color("#506471"),false,1)
		word(rect.position+Vector2(13,rect.size.y*.5+5),caption,15,PAPER,true)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and arena.mode!="play":
		for id in buttons:
			if buttons[id].has_point(event.position/factor):
				match id:
					"action": arena.primary_action()
					"shop": arena.open_shop()
					"back": arena.close_shop()
					"record": arena.toggle_record()
					_:
						if id.begins_with("gun"): arena.choose_weapon(int(id.trim_prefix("gun")))
				accept_event()
				break

func _draw() -> void:
	if not arena: return
	buttons.clear()
	factor = minf(size.x/1280.0,size.y/720.0)
	if factor<=0: return
	width=size.x/factor
	height=size.y/factor
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*factor)
	if arena.mode=="play":
		hud()
	elif arena.mode=="shop":
		armory()
	else:
		menu()

func menu() -> void:
	var panel := 467.0
	draw_rect(Rect2(0,0,panel,height),Color("#111d28"))
	draw_rect(Rect2(panel,0,2,height),Color("#689a9c"))
	draw_rect(Rect2(panel+2,0,width-panel-2,height),Color(0.05,.09,.14,.14))
	logo(Vector2(61,55),16,MINT)
	word(Vector2(91,61),"INWARD  /  ARCADE",17,PAPER,true)
	line(Vector2(43,92),Vector2(panel-40,92),Color("#40515e"))
	var mid := height*.49
	word(Vector2(43,mid-97),"SIX DISTRICTS   /   ONE CUBE",14,MINT,true)
	var title := "SIXFOLD"
	var intro := "Survive the next wave."
	var sub := "Three lives. Each wave brings tougher patrols."
	var second := "Run over an edge to shift gravity."
	var action := "Deploy"
	match arena.mode:
		"pause":
			title="PAUSED"
			intro="Run suspended."
			sub="Wave %d   •   %d / %d sentinels cleared." % [arena.wave,arena.kills,arena.total]
			second="Resume to return to the current district."
			action="Resume"
		"lost","respawn":
			title="OFFLINE"
			sub="%d / %d sentinels   •   %s   •   %d CR" % [arena.kills,arena.total,clock_text(arena.elapsed),arena.credits]
			if arena.mode=="lost":
				intro="Out of lives on wave %d." % arena.wave
				second="%d sentinels cleared this run." % arena.run_kills
				action="New run"
			else:
				intro="%d %s remaining." % [arena.lives,"life" if arena.lives==1 else "lives"]
				second="Returning to wave %d in %d s." % [arena.wave,ceili(arena.respawn_time)]
				action="Respawn"
	word(Vector2(38,mid-20),title,88)
	word(Vector2(45,mid+25),intro,28)
	word(Vector2(45,mid+59),sub,19,MUTED)
	word(Vector2(45,mid+86),second,19,MUTED)
	button("action",Rect2(44,mid+115,193,48),action,true)
	if arena.mode not in ["lost","respawn"]:
		button("shop",Rect2(248,mid+115,173,48),"Armory  [B]",false)
	var y := height-150
	line(Vector2(44,y-23),Vector2(panel-44,y-23),Color("#40515e"))
	word(Vector2(44,y+5),"WASD Move   Shift Sprint   Space Jump   Esc Pause",14,PAPER,true)
	word(Vector2(44,y+32),"Mouse Aim + attack   Wheel/Q Swap   R Reload",14,MUTED,true)
	var caption := "Record firing sound"
	if arena.record_player!=null: caption="Stop recording"
	elif arena.custom_shot!=null: caption="Re-record pulse"
	button("record",Rect2(44,y+58,195,35),caption,false)
	word(Vector2(248,y+80),"MIC  /  1.5 S" if arena.record_note=="" else str(arena.record_note),13,MUTED,true)
	var px := panel+30
	draw_rect(Rect2(px,36,225,33),Color("#162633"))
	draw_rect(Rect2(px,36,4,33),MINT)
	word(Vector2(px+15,58),"CUBE INTERIOR  /  01",15,PAPER,true)
	var low := height-47
	draw_rect(Rect2(px,low-54,237,69),Color("#152431"))
	var face: int = arena.current_face
	word(Vector2(px+14,low-31),"DISTRICT  %02d / 06" % (face+1),13,MINT,true)
	word(Vector2(px+14,low-1),Surface.NAMES[face],27)
	logo(Vector2(width-56,height-52),23,PAPER)

func armory() -> void:
	draw_rect(Rect2(0,0,width,height),Color("#07111acb"))
	var origin := Vector2((width-982)*.5,(height-622)*.5)
	draw_rect(Rect2(origin,Vector2(982,622)),Color("#14222d"))
	draw_rect(Rect2(origin,Vector2(982,3)),MINT)
	word(origin+Vector2(32,57),"ARMORY",45)
	word(origin+Vector2(764,51),"%04d   CR" % arena.credits,27,MINT,true)
	word(origin+Vector2(33,86),"10 credits per kill. Each weapon comes with one loaded magazine and three spares.",17,MUTED)
	for i in range(arena.WEAPONS.size()):
		var item: Dictionary=arena.WEAPONS[i]
		var p := origin+Vector2(32+(i%3)*310,103+floori(i/3.0)*216)
		var c := Color(item.color)
		draw_rect(Rect2(p,Vector2(295,205)),Color("#1c303d"))
		draw_rect(Rect2(p,Vector2(295,3)),c)
		for piece: Array in profiles[i]:
			var r: Rect2=piece[0]
			draw_rect(Rect2(p+Vector2(168,38)+r.position*152,r.size*152),piece[1])
		word(p+Vector2(15,94),item.name,24)
		var damage := "%d × %d" % [item.pellets,item.damage] if item.has("pellets") else str(item.damage)
		word(p+Vector2(16,120),"%s DMG    %d ROUNDS" % [damage,item.mag],15,MUTED,true)
		word(p+Vector2(16,144),"%.1f SHOTS / S" % (1.0/float(item.interval)),14,MUTED,true)
		var caption: String="Buy  /  %d CR" % item.price
		var equipped: bool=i==arena.weapon and not arena.sword.visible
		if arena.magazines[i]>=0: caption="Equipped" if equipped else "Equip"
		var buy_rect:=Rect2(p+Vector2(15,157),Vector2(265,35))
		if equipped:
			draw_rect(buy_rect,Color("#253e45"))
			word(buy_rect.position+Vector2(13,23),caption,15,c,true)
		else:
			button("gun%d" % i,buy_rect,caption,arena.credits>=int(item.price) or arena.magazines[i]>=0)
	word(origin+Vector2(33,553),arena.shop_note,17,PAPER)
	button("back",Rect2(origin+Vector2(32,569),Vector2(183,36)),"Back   [Esc]",false)

func clock_text(value: float) -> String:
	return "%02d:%02d" % [int(value)/60,int(value)%60]

func hud() -> void:
	var f: int = arena.current_face
	var accent := Color(Surface.COLORS[f])
	draw_rect(Rect2(26,24,222,63),Color("#132332e8"))
	draw_rect(Rect2(26,24,4,63),accent)
	word(Vector2(44,47),"DISTRICT   %02d / 06" % (f+1),14,accent,true)
	word(Vector2(44,76),Surface.NAMES[f],26)
	draw_rect(Rect2(width-232,24,206,63),Color("#132332e8"))
	word(Vector2(width-215,47),"WAVE %02d" % arena.wave,13,MUTED,true)
	word(Vector2(width-215,76),"%02d / %02d" % [arena.kills,arena.total],26)
	word(Vector2(width-106,74),clock_text(arena.elapsed),15,MINT,true)
	if arena.face_banner>0:
		var msg := "%02d   /   %s" % [f+1,Surface.NAMES[f].to_upper()]
		if arena.elapsed<2:
			msg="WAVE %02d   /   %s" % [arena.wave,Surface.NAMES[f].to_upper()]
		var span := mono.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		word(Vector2((width-span)*.5,97),msg,20,accent,true)
	var center := Vector2(width,height)*.5
	var gap := 5.0+float(arena.recoil)*6
	for dir: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		line(center+dir*gap,center+dir*(gap+6),PAPER,2)
	draw_circle(center,1.4,MINT)
	if arena.hit_flash>0:
		for dir: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
			line(center+dir*7,center+dir*11,ORANGE,2)
	if arena.tracker!=null:
		var p: Vector3 = arena.tracker.feet + Surface.up_at(arena.tracker.feet)*2.4
		var dist: int = roundi(arena.feet.distance_to(arena.tracker.feet))
		draw_rect(Rect2(26,98,222,29),Color("#132332d9"))
		word(Vector2(43,118),"CONTACT  %02d M  /  %s" % [dist,Surface.NAMES[Surface.district(arena.tracker.feet)].to_upper()],13,ORANGE,true)
		if not arena.camera.is_position_behind(p):
			var pos: Vector2 = arena.camera.unproject_position(p)/factor
			if Rect2(28,100,width-56,height-204).has_point(pos):
				draw_polyline(PackedVector2Array([pos+Vector2(-5,-4),pos+Vector2(0,1),pos+Vector2(5,-4)]),ORANGE,2,true)
	draw_rect(Rect2(26,height-93,225,65),Color("#132332ef"))
	word(Vector2(44,height-66),"SUIT    /    LIVES %d" % arena.lives,13,MUTED,true)
	if arena.protection>0:
		word(Vector2(32,height-105),"SHIELD  %.1f S" % arena.protection,14,MINT,true)
	word(Vector2(44,height-38),"%03d" % arena.health,25)
	for i in range(10):
		draw_rect(Rect2(104+i*13,height-55,9,14),MINT if arena.health>i*10 else Color("#40535b"))
	draw_rect(Rect2(width-246,height-93,220,65),Color("#132332ef"))
	if arena.sword.visible:
		word(Vector2(width-229,height-66),"NEON SABRE",14,MINT,true)
		word(Vector2(width-229,height-41),"Wheel / Q to swap",16,PAPER,true)
	else:
		var status: String=arena.WEAPONS[arena.weapon].name.to_upper()
		if arena.reload_time>0: status="RELOADING"
		elif arena.ammo==0: status="OUT OF AMMO   WHEEL/Q SWAP"
		word(Vector2(width-229,height-66),status,13,MUTED,true)
		word(Vector2(width-229,height-38),"%02d" % arena.ammo,28,MINT)
		word(Vector2(width-181,height-40),"/ %d RESERVE" % arena.reserves[arena.weapon],15,MUTED,true)
	draw_rect(Rect2(width-246,height-126,220,27),Color("#132332ef"))
	word(Vector2(width-229,height-107),"[B] ARMORY    %03d CR" % arena.credits,14,MINT,true)
	for kind in range(2):
		var needed: bool=arena.health<70 if kind==0 else arena.ammo+arena.reserves[arena.weapon]<=arena.WEAPONS[arena.weapon].mag
		var supply: Node3D=arena.supply_nodes[2*f+kind]
		if needed and supply.visible:
			var delta: Vector3=arena.orientation.inverse()*(supply.position-arena.feet)
			var bearing: String=("RIGHT" if delta.x>0 else "LEFT") if absf(delta.x)>absf(delta.z) else ("AHEAD" if delta.z<0 else "BEHIND")
			var y := height-151-29*kind
			draw_rect(Rect2(width-246,y-4,220,24),Color("#132332ef"))
			word(Vector2(width-232,y+13),"%s  %d M  %s" % ["AID" if kind==0 else "AMMO",roundi(delta.length()),bearing],14,MINT,true)
	if arena.notice_time>0:
		var span := mono.get_string_size(arena.pickup_notice,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		word(Vector2((width-span)*.5,height-70),arena.pickup_notice,18,MINT,true)
	if arena.hurt_flash>0:
		draw_rect(Rect2(0,0,width,height),Color(1,.18,.12,arena.hurt_flash*.55))
