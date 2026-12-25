extends SceneTree
## Records what a match sounds like, and which sounds were played when. Needs no graphics card.
## godot --headless --path . -s tools/record_sound.gd -- out=tmp/a.wav sec=40 hero=tamsin auto=1 skip=240 seed=3      (other options: view/main.gd)
var opts := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opts[kv[0]] = kv[1] if kv.size() > 1 else ""
	_run()

func _run() -> void:
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	while main.match_view == null or main.match_view.hud == null or main.match_view.world.t < float(opts.get("skip", "0")) - 1.0:
		await process_frame
	var s: Sfx = main.sfx
	for k: String in s.volume:
		if opts.has(k):
			s.set_volume(k, float(opts[k]))
	Engine.time_scale = float(opts.get("fast", "1"))      # only for counting moods and sounds; what is recorded then makes no sense
	var share := {}
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	rec.set_recording_active(true)
	var log := FileAccess.open(str(opts.out).get_basename() + ".txt", FileAccess.WRITE)
	var seen := {}
	var mood := ""
	var most := 0
	var second := -1
	var heat: Array[float] = []
	var line: AudioStream = null
	if opts.has("chatter") and main.match_view.me:
		main.match_view.me.is_player = true      # small talk is only for a hero someone is playing
	var cost := 0.0
	var frames := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < float(opts.get("sec", "30")) * 1000.0:
		await process_frame
		var now := (Time.get_ticks_msec() - t0) / 1000.0
		share[s.mood] = share.get(s.mood, 0.0) + root.get_process_delta_time()
		if s.mood != mood:
			mood = s.mood
			log.store_line("%.2f  music: %s" % [now, mood])
		for h in s.active:
			if not seen.has(h.get_instance_id()):
				seen[h.get_instance_id()] = h
				log.store_line("%.2f  %s  rank %d  %.1f dB  %s" % [now, h.name, h.rank, h.p.volume_db, h.p.bus])
		most = maxi(most, s.active.size())
		heat.append(s.heat)
		if s.speaker.playing and s.speaker.stream != line:
			line = s.speaker.stream
			log.store_line("%.2f  says: %s" % [now, str(s.streams.find_key(line)).get_file()])
		elif not s.speaker.playing:
			line = null
		if int(now) != second:
			second = int(now)
			log.store_line("%.2f  heat: %.2f  t %.0f  kills %s" % [now, s.heat, main.match_view.world.t if main.match_view else 0.0, main.match_view.world.team_kills if main.match_view else []])
		if main.match_view and main.match_view.over:
			break
		var a := Time.get_ticks_usec()
		s.tick(0.0)
		s._process(0.0)
		cost += Time.get_ticks_usec() - a
		frames += 1
	rec.set_recording_active(false)
	rec.get_recording().save_to_wav(opts.out)
	log.store_line("sounds %d  most at once %d  match time %.0f" % [seen.size(), most, main.match_view.world.t if main.match_view else 0.0])
	print("saved %s  sounds %d  most at once %d  %.0f us a frame" % [opts.out, seen.size(), most, cost / maxi(1, frames)])
	heat.sort()
	print("seconds of each mood: ", share, "  heat at 50, 75, 90, 95, 99%: ", [0.5, 0.75, 0.9, 0.95, 0.99].map(func(q: float) -> float: return snappedf(heat[int(q * (heat.size() - 1))], 0.01)))
	quit()
