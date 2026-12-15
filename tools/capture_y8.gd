## Continuous, unmodified gameplay. This pilot only sends normal keyboard/mouse
## controls. No teleports, spawned targets, invulnerability, or edited inventory.
extends SceneTree

const Surface = preload("res://game/surface.gd")
var arena
var frame := 0
var output := "res://builds/y8/capture"

func _initialize() -> void:
	call_deferred("begin")

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func begin() -> void:
	seed(20261114)
	var standard := "--standard" in OS.get_cmdline_user_args()
	if standard: output="res://builds/y8/capture-standard"
	DirAccess.make_dir_recursive_absolute(output)
	root.size=Vector2i(760,570) if standard else Vector2i(1280,720)
	arena=load("res://generated/arena.tscn").instantiate()
	root.add_child(arena)
	# A fixed tick makes offline movie capture independent of rendering speed.
	arena.set_physics_process(false)
	key(KEY_ENTER,true)
	key(KEY_ENTER,false)
	process_frame.connect(record_frame)

func record_frame() -> void:
	if frame>=660:
		print("Y8 continuous capture: wave=%d kills=%d lives=%d" % [arena.wave,arena.run_kills,arena.lives])
		arena.queue_free()
		quit()
		return
	if arena.mode!="play":
		key(KEY_ENTER,true)
		key(KEY_ENTER,false)
	var target=null
	var nearest := 36.0
	for enemy in arena.enemies:
		var distance: float=enemy.feet.distance_to(arena.feet)
		var eye: Vector3=enemy.feet+Surface.up_at(enemy.feet)*1.4
		if Surface.district(enemy.feet)==arena.current_face and distance<nearest and not arena.blocked(arena.camera.position,eye):
			nearest=distance
			target=enemy
	var turn := InputEventMouseMotion.new()
	if target!=null:
		var offset: Vector3=target.feet+Surface.up_at(target.feet)*1.42-arena.camera.position
		var flat: Vector3=offset-arena.orientation.y*offset.dot(arena.orientation.y)
		var yaw: float=(-arena.orientation.z).signed_angle_to(flat.normalized(),arena.orientation.y)
		var pitch: float=atan2(offset.dot(arena.orientation.y),flat.length())
		turn.relative=Vector2(-clampf(yaw,-.08,.08)/.0021,-clampf(pitch-arena.pitch,-.04,.04)/.0021)
	else:
		turn.relative=Vector2(1.2,0)
	Input.parse_input_event(turn)
	Input.flush_buffered_events()
	key(KEY_W,target==null)
	key(KEY_D,target!=null and (frame/90)%2==0)
	key(KEY_A,target!=null and (frame/90)%2==1)
	var shot:=InputEventMouseButton.new()
	shot.button_index=MOUSE_BUTTON_LEFT
	shot.pressed=target!=null
	Input.parse_input_event(shot)
	Input.flush_buffered_events()
	arena._physics_process(1.0/30)
	frame+=1
	if frame in [90,180,300,420,540,630]:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/gameplay-%03d.png" % frame)
