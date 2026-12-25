extends SceneTree
## Checks the sound rules without anyone listening: every sound a hero can make exists, takes do not repeat, important sounds win,
## music follows the match, voices never overlap.   godot --headless --path . -s tools/sound_test.gd
var fails := 0

func check(label: String, ok: bool, extra := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, extra])
	fails += 0 if ok else 1

func _initialize() -> void:
	_run()

func wait(s: float) -> void:
	await create_timer(s).timeout

func _run() -> void:
	var s := Sfx.new()
	root.add_child(s)
	await process_frame
	# Files
	var missing: Array[String] = []
	var parts := {"line": ["", "_fly", "_hit"], "blast": ["", "_fly", "_hit"], "nova": ["", "_hit"], "cone": ["", "_hit"], "dash": [""], "zone": ["", "_fly"], "buff": [""], "ally": [""]}
	for key: String in Heroes.DB:
		var own := s.bank.has("atk_" + key)
		for n: String in ["atk_" + key, "hit_" + key]:
			if not s.bank.has(n) and own:
				missing.append(n)
		for i in 4:
			for p: String in parts[Heroes.DB[key].abilities[i].kind]:
				if own and not s.bank.has("%s_%s%s" % [key, Sfx.SLOT[i], p]):
					missing.append("%s_%s%s" % [key, Sfx.SLOT[i], p])
	var called := RegEx.create_from_string("\\b(?:play|_start|at)\\(\"([a-z_]+)\"[,)]")
	for f in ["view/sfx.gd", "view/match_view.gd", "view/hud.gd", "view/menu.gd"]:
		for m in called.search_all(FileAccess.get_file_as_string("res://" + f)):
			var n := m.get_string(1)
			if not s.bank.has(Sfx.ALIAS.get(n, n)):
				missing.append(n)
	for n: String in Sfx.ALIAS.values():
		if not s.bank.has(n):
			missing.append(n)
	check("every sound the game asks for exists", missing.is_empty(), str(missing))
	var t0 := Time.get_ticks_usec()
	var files := 0
	for n: String in s.bank:
		for f: String in s.bank[n]:
			files += 1
			if s._load(f) == null or s._load(f).get_length() <= 0.01:
				check("loads " + f, false)
	print("      %d files loaded in %.0f ms" % [files, (Time.get_ticks_usec() - t0) / 1000.0])
	# Takes
	var same := 0
	var was := ""
	for i in 300:
		var now := s._take("hit_osk")
		same += 1 if now == was else 0
		was = now
	check("no take twice in a row", same == 0, "%d of 300" % same)
	# Importance: fill every player with small sounds, then ask for an important one
	s.half = 14.0
	for i in 200:
		s.clock += 0.2
		s._start("%s_%s" % [Heroes.DB.keys()[i % 10], Sfx.SLOT[i % 4]], Vector2(i % 9 - 4, 0), 1.0, 1.0, 1)
	var busy := s.active.size()
	check("small sounds cannot use more players than there are", busy <= Sfx.POOL + Sfx.FLAT, str(busy))
	check("an important sound always gets a player", s._start("osk_r_hit", Vector2.ZERO, 1.0, 1.0, 4) != null)
	for i in 60:
		s.clock += 0.2
		s._start("%s_%s" % [Heroes.DB.keys()[i % 10], Sfx.SLOT[i % 4]], Vector2.ZERO, 1.0, 1.0, 1)
	check("and keeps it", s.active.any(func(h: Sfx.Heard) -> bool: return h.name == "osk_r_hit" and h.p.playing))
	# Place
	var l := s._start("click", Vector2(-10, 0))
	var r := s._start("denied", Vector2(10, 0))
	check("left is left and right is right", l and r and l.p.position.x < r.p.position.x, "%s %s" % [l.p.position if l else null, r.p.position if r else null])
	check("far away is silent", s._start("ping", Vector2(60, 0)) == null)
	# Volume and dips
	s.set_volume("music", 0.5)
	check("volumes are separate", is_equal_approx(s.get_volume("music"), 0.5) and is_equal_approx(s.get_volume("effects"), 1.0))
	await wait(3.5)
	var bus := AudioServer.get_bus_index("Music")
	var before := AudioServer.get_bus_volume_db(bus)
	s.play("tower_fall")
	await wait(0.3)
	var during := AudioServer.get_bus_volume_db(bus)
	await wait(4.5)
	var after := AudioServer.get_bus_volume_db(bus)
	check("music dips under a falling tower and comes back", during < before - 5.0 and after > before - 1.5, "%.1f, %.1f, %.1f dB" % [before, during, after])
	# Voices: stand-in files made here, removed afterwards
	var had := DirAccess.dir_exists_absolute("res://audio/voice")
	if not had:
		DirAccess.make_dir_absolute("res://audio/voice")
		var tone := AudioStreamWAV.new()
		tone.format = AudioStreamWAV.FORMAT_16_BITS
		tone.mix_rate = 22050
		var d := PackedByteArray()
		d.resize(22050)
		tone.data = d
		for n in ["osk_kill_1", "osk_kill_2", "osk_ult_1", "announcer_first_1", "announcer_self_1"]:
			tone.save_to_wav("res://audio/voice/%s.wav" % n)
		s.lines = s._scan("res://audio/voice/")
		check("voice files are found without importing", s.lines.has("osk_kill") and s.lines.osk_kill.size() == 2)
		s.say("osk", "kill")
		s.announce("first")
		s.announce("self")
		await wait(0.1)
		check("one voice at a time, the rest wait", s.speaker.playing and s.queue.size() == 2)
		await wait(2.2)
		check("waiting lines are spoken in turn", s.queue.is_empty())
		for f in DirAccess.get_files_at("res://audio/voice"):
			DirAccess.remove_absolute("res://audio/voice/" + f)
		DirAccess.remove_absolute("res://audio/voice")
		s.lines = {}
	s.say("osk", "kill")
	check("silent without voice files", s.queue.is_empty())
	# Music
	check("all layers are there and equally long", Sfx.LAYERS.all(func(x: String) -> bool: return absf(s._load(s.bank["stem_" + x][0]).get_length() - 53.333) < 0.02))
	print("DONE fails=%d" % fails)
	quit(1 if fails else 0)
