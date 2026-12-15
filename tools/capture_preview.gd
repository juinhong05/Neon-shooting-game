extends SceneTree

const Surface = preload("res://game/surface.gd")
var arena
var frame := 0
var segment := -1

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	seed(20261113)
	arena=load("res://generated/arena.tscn").instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.set_process_input(false)
	root.size=Vector2i(1920,1080)
	process_frame.connect(record_frame)

func record_frame() -> void:
	if frame>=540:
		arena.queue_free()
		quit()
		return
	var next_segment := frame/180
	if next_segment!=segment:
		segment=next_segment
		arena.start_round()
		var face: int = [0,1,2][segment]
		arena.feet=Surface.point(face,0,-25 if segment==0 else 23)
		arena.current_face=face
		arena.orientation=Surface.frame(Surface.UP[face],-Surface.BACK[face])
		arena.pitch=.12 if segment==0 else 0.0
		arena.update_camera()
		if segment==2:
			# Stage a purchased weapon for the final montage shot.
			arena.credits=80
			arena.open_shop()
			arena.choose_weapon(1)
			arena.close_shop()
	var local_frame := frame%180
	if arena.mode=="pause": arena.resume_game()
	if segment==0:
		arena.walk(-arena.orientation.z*6.9/30.0)
	else:
		var target=null
		var nearest := 40.0
		for enemy in arena.enemies:
			var distance: float=enemy.feet.distance_to(arena.feet)
			var eye: Vector3=enemy.feet+Surface.up_at(enemy.feet)*1.25
			if Surface.district(enemy.feet)==arena.current_face and distance<nearest and not arena.blocked(arena.camera.position,eye):
				nearest=distance
				target=enemy
		if target!=null:
			var offset: Vector3=target.feet-arena.feet
			arena.orientation=arena.orientation.slerp(Surface.frame(Surface.up_at(arena.feet),offset),.20).orthonormalized()
			arena.pitch=-atan2(.20,maxf(1.0,offset.length()))
			arena.update_camera()
			if local_frame>15: arena.fire()
			arena.walk(arena.orientation.x*sin(local_frame*.055)*2.0/30.0)
		else:
			arena.walk(-arena.orientation.z*3.0/30.0)
	arena._physics_process(1.0/30.0)
	frame+=1
