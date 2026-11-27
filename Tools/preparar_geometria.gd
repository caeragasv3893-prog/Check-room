extends SceneTree
# Run from the project folder: godot --headless --path . --script res://Tools/preparar_geometria.gd
# Collisions and original CSG nodes remain in the scenes; only their drawing is batched.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://Graphics/Static")
	for name in ["Lobby", "SalaDeEspera", "Arquivo", "Banco"]:
		var room: Node3D = load("res://Cenas/" + name + ".tscn").instantiate()
		root.add_child(room)
		await process_frame
		await process_frame
		var groups: Dictionary = {}
		var source_count := 0
		for child in room.get_children():
			if not child is CSGShape3D:
				continue
			var shape := child as CSGShape3D
			var source := shape.bake_static_mesh()
			if source == null:
				push_error("No mesh for " + str(shape.get_path()))
				quit(1)
				return
			for index in source.get_surface_count():
				var material := shape.material_override if shape.material_override else source.surface_get_material(index)
				var key := material.get_instance_id() if material else 0
				if not groups.has(key):
					var surface := SurfaceTool.new()
					surface.begin(Mesh.PRIMITIVE_TRIANGLES)
					surface.set_material(material)
					groups[key] = surface
				groups[key].append_from(source, index, shape.transform)
			source_count += 1
		var mesh := ArrayMesh.new()
		for surface in groups.values():
			surface.commit(mesh)
		var error := ResourceSaver.save(mesh,"res://Graphics/Static/" + name + ".res",ResourceSaver.FLAG_COMPRESS)
		print("STATIC_BATCH ",name," shapes=",source_count," surfaces=",mesh.get_surface_count()," saved=",error)
		if error != OK:
			quit(1)
			return
		# Stop ambient players if a future room scene gains its own audio.
		room.queue_free()
		await process_frame
	quit()
