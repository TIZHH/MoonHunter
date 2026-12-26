extends SceneTree

func _initialize():
	var f=FileAccess.open("res://dist/Godot-Notices.txt",FileAccess.WRITE)
	f.store_line(Engine.get_license_text())
	var licenses=Engine.get_license_info()
	for component in Engine.get_copyright_info():
		f.store_line("\n"+component.name)
		for part in component.parts:
			for notice in part.copyright:
				f.store_line(notice)
			f.store_line(part.license)
	for k in licenses:
		f.store_line("\n"+k+"\n"+licenses[k])
	f.close()
	quit()
