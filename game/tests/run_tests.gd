extends SceneTree

func _init() -> void:
	var total := 0
	var failed := 0
	for file in DirAccess.open("res://tests").get_files():
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			print("FAIL load ", file)
			failed += 1
			continue
		var suite: Object = script.new()
		for info in suite.get_method_list():
			var method: String = info["name"]
			if not method.begins_with("test_"):
				continue
			total += 1
			var result: Variant = suite.call(method)
			if not (result is String and result == ""):
				failed += 1
				print("FAIL ", file, " ", method, " ", result)
	print("tests=", total, " failed=", failed)
	quit(1 if failed > 0 or total == 0 else 0)
