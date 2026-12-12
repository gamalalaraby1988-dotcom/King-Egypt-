extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var layout_script := load("res://scripts/approved_city_layout.gd") as Script
	if layout_script == null:
		push_error("Could not load approved city layout script.")
		quit(1)
		return
	var holder := Node3D.new()
	holder.set_script(layout_script)
	for index in range(8):
		holder.call("_add_stone_bench", holder, "StoneBenchTest_%02d" % index, Vector3(float(index) * 4.0, 0.0, 0.0))
	await process_frame
	var valid := 0
	for index in range(8):
		var bench := holder.get_node_or_null("StoneBenchTest_%02d" % index) as Node3D
		if bench == null:
			continue
		var model := bench.find_child("objBench", true, false)
		var unwanted_cube := bench.find_child("Cube", true, false)
		var body := bench.get_node_or_null("StoneBenchCollision") as StaticBody3D
		var has_collision := body != null and body.get_child_count() > 0 and body.get_child(0) is CollisionShape3D
		print("STONE_BENCH_DEBUG index=", index, " children=", bench.get_children().map(func(child): return child.name), " model=", model != null, " cube=", unwanted_cube != null, " collision=", has_collision)
		if model != null and unwanted_cube == null and has_collision:
			valid += 1
	if valid != 8:
		push_error("Stone bench integration failed: %d/7 models passed." % valid)
		quit(1)
		return
	print("STONE_BENCH_INTEGRATION_RESULT models=8 cube_removed=true collision=present status=passed")
	quit(0)
