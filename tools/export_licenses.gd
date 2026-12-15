extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Pass the output filename after --")
		quit(1)
		return
	var output := FileAccess.open(args[0],FileAccess.WRITE)
	if output==null:
		push_error("Cannot write engine license notices")
		quit(1)
		return
	output.store_string("Godot Engine\n"+Engine.get_license_text()+"\n\nEngine components\n")
	for component in Engine.get_copyright_info():
		output.store_string("\n"+str(component.name)+"\n")
		for part in component.parts:
			for holder in part.copyright: output.store_string(str(holder)+"\n")
			output.store_string("License "+str(part.license)+"\n")
	var licenses := Engine.get_license_info()
	for name in licenses:
		output.store_string("\n"+str(name)+"\n"+str(licenses[name])+"\n")
	output.close()
	quit()
