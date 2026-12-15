## Render original promotional layouts from Sixfold gameplay and vector type.
extends SceneTree

class Poster extends Control:
	var shot: Texture2D
	var size_px: Vector2
	var font := SystemFont.new()
	var small := SystemFont.new()
	var ink := Color("#0c1822")
	var mint := Color("#70f8d5")
	func _draw() -> void:
		var w:=size_px.x
		var h:=size_px.y
		var portrait:=h>w
		var scale:=w/1080.0 if portrait else w/1920.0
		var s:=shot.get_size()
		var box:=Rect2(0,0,w,h)
		var factor:=maxf(w/s.x,h/s.y)
		var crop:=Vector2(w,h)/factor
		draw_texture_rect_region(shot,box,Rect2((s-crop)*.5,crop))
		# Solid editorial title panels obscure the captured HUD in promotional art.
		var top:=h*.27 if portrait else h*.25
		draw_rect(Rect2(0,0,w,top),ink)
		draw_rect(Rect2(0,h*.82,w,h*.18),ink)
		draw_rect(Rect2(w*.065,top-8*scale,w*.87,4*scale),mint)
		font.font_names=PackedStringArray(["Bahnschrift","Arial"])
		font.font_weight=700
		small.font_names=PackedStringArray(["Consolas","Arial"])
		var title_size:=int(w*.147 if portrait else w*.108)
		var title_y:=top*.69
		draw_string(font,Vector2(w*.06,title_y),"SIXFOLD",HORIZONTAL_ALIGNMENT_LEFT,-1,title_size,Color("#f2f1e9"))
		var tag_size:=int(w*.028 if portrait else w*.018)
		draw_string(small,Vector2(w*.066,top*.89),"SIX DISTRICTS. ONE CUBE.",HORIZONTAL_ALIGNMENT_LEFT,-1,tag_size,mint)
		var label_size:=int(w*.033 if portrait else w*.024)
		draw_string(font,Vector2(w*.065,h*.89),"GRAVITY SHIFTS.",HORIZONTAL_ALIGNMENT_LEFT,-1,label_size,Color("#f2f1e9"))
		draw_string(font,Vector2(w*.065,h*.94),"THE FIGHT CONTINUES.",HORIZONTAL_ALIGNMENT_LEFT,-1,label_size,Color("#f2f1e9"))

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size=Vector2i.ZERO
	var destination:="res://submission/y8/media"
	DirAccess.make_dir_recursive_absolute(destination)
	var image:=Image.load_from_file("res://builds/y8/capture/gameplay-090.png")
	var texture:=ImageTexture.create_from_image(image)
	for format in [[1920,1080,"landscape"],[1080,1920,"portrait"],[760,570,"game-card"]]:
		root.size=Vector2i(format[0],format[1])
		var poster:=Poster.new()
		poster.shot=texture
		poster.size_px=Vector2(format[0],format[1])
		root.add_child(poster)
		await process_frame
		await RenderingServer.frame_post_draw
		var picture:=root.get_texture().get_image()
		picture.save_jpg(destination+"/sixfold-%s-%dx%d.jpg" % [format[2],format[0],format[1]],.95)
		poster.queue_free()
		await process_frame
	print("Y8 promotional images rendered at all three exact sizes.")
	quit()
