extends RefCounted

var runner


func test_manifest_ids_load() -> void:
	runner.check(Art.texture(&"pilot_run") != null, "pilot_run texture loads")
	var sf := Art.frames({&"run": &"pilot_run"})
	runner.check(sf.get_frame_count(&"run") == int(Art.entry(&"pilot_run")["frames"]), "frame count from manifest")
	runner.check(Art.sfx(&"sfx_jump") != null, "sfx loads")
