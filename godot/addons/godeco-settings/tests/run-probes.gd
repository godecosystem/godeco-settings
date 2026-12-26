extends SceneTree

## Discovers every probe script in tests/probes/ and runs each in its own headless Godot
## process, printing a PASS/FAIL summary and exiting non-zero if any probe failed.
const PROBE_DIRECTORY: String = "res://addons/godeco-settings/tests/probes"
const PROBE_TIMEOUT_SECONDS: float = 60.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var probes: PackedStringArray = _discover_probes()
	if probes.is_empty():
		_emit_error("Godeco Settings test suite failed: no probe scripts found in %s." % PROBE_DIRECTORY)
		quit(1)
		return

	print("\n=========================================")
	print("🚀 Starting Godeco Settings Test Suite")
	print("=========================================\n")

	var failed_probes: PackedStringArray = []
	var project_path: String = ProjectSettings.globalize_path("res://")
	var godot_path: String = OS.get_executable_path()
	for probe: String in probes:
		var probe_path: String = "%s/%s" % [PROBE_DIRECTORY, probe]
		print("-----------------------------------------")
		print("🏃 Running: %s" % probe)
		print("-----------------------------------------")

		var process_id: int = OS.create_process(
			godot_path,
			["--headless", "--path", project_path, "--script", probe_path],
			false,
		)
		if process_id < 0:
			_emit_error("FAIL: Could not start %s" % probe)
			failed_probes.append(probe)
			continue

		var deadline_msec: int = Time.get_ticks_msec() + int(PROBE_TIMEOUT_SECONDS * 1000.0)
		var timed_out := false
		while OS.is_process_running(process_id):
			if Time.get_ticks_msec() >= deadline_msec:
				timed_out = true
				OS.kill(process_id)
				break
			await create_timer(0.05).timeout

		if timed_out:
			_emit_error("FAIL: %s timed out after %.0f seconds" % [probe, PROBE_TIMEOUT_SECONDS])
			failed_probes.append(probe)
		elif OS.get_process_exit_code(process_id) == 0:
			print("✅ PASS: %s" % probe)
		else:
			_emit_error("FAIL: %s exited with code %d" % [probe, OS.get_process_exit_code(process_id)])
			failed_probes.append(probe)
		print("")

	print("=========================================")
	if failed_probes.is_empty():
		print("✅ ALL PROBES PASSED SUCCESSFULLY!")
		print("=========================================\n")
		quit(0)
		return

	_emit_error("TEST SUITE FAILED: %s" % ", ".join(failed_probes))
	print("=========================================\n")
	quit(1)

func _emit_error(message: String) -> void:
	print("❌ " + message)
	if OS.get_environment("GITHUB_ACTIONS") == "true":
		print("::error title=Godeco Settings probe failure::%s" % message)

func _discover_probes() -> PackedStringArray:
	var directory: DirAccess = DirAccess.open(PROBE_DIRECTORY)
	if directory == null:
		_emit_error("Godeco Settings test suite could not open %s." % PROBE_DIRECTORY)
		return []

	var probes: PackedStringArray = []
	for file_name: String in directory.get_files():
		if file_name.ends_with(".gd"):
			probes.append(file_name)
	probes.sort()
	return probes