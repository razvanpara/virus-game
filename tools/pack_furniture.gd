extends SceneTree
## Turns what tools/furniture.py wrote into meshes with levels of detail.
##   Godot --headless --path . -s tools/pack_furniture.gd -- <dir>


func _init() -> void:
	var from := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://assets/furniture")
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + f))
		var v := Marshalls.base64_to_raw(d.v).to_float32_array()
		var n := Marshalls.base64_to_raw(d.n).to_float32_array()
		var c := Marshalls.base64_to_raw(d.c).to_float32_array()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in v.size() / 3:
			st.set_normal(Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]))
			st.set_color(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
			st.add_vertex(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
		st.index()
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		im.generate_lods(60.0, 25.0, [])
		ResourceSaver.save(im.get_mesh(), "res://assets/furniture/%s.res" % f.get_basename(), ResourceSaver.FLAG_COMPRESS)
	quit()
