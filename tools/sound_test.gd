extends SceneTree
## Plays a stretch of a bot match (or the menu) and reports what was heard: how often each sound started, how loud the mix is, which moods the music went
## through, and names that were asked for but do not exist.
##   godot --path . --audio-driver Dummy -s tools/sound_test.gd -- seed=2 from=300 secs=40 [town=iquitos] [record=/path.wav]
func _initialize() -> void:
	var o := {"seed": "2", "from": "300", "secs": "40", "record": "", "hero": "carmela", "town": "naples"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var main: Node = load("res://view/main.gd").new()
	main.opts = {"hero": o.hero, "auto": "1", "seed": o.seed, "quality": "0", "town": o.town}
	Engine.max_fps = 60
	root.add_child.call_deferred(main)
	while main.get("match_view") == null:
		await process_frame
	var v: MatchView = main.match_view
	var skip := float(o.from)
	while v.world.t < skip:
		v.world.step()
		v.world.events.clear()
	var s: Sfx = main.sfx
	s.set_levels(0.8, 0.4)
	s.missed.clear()
	s.count.clear()
	var rec: AudioEffectRecord
	if o.record != "":
		rec = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, rec)
		rec.set_recording_active(true)
	var moods := {}
	var peak := {}
	var most := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < float(o.secs) * 1000.0:
		await process_frame
		moods[s.mood] = moods.get(s.mood, 0) + 1
		most = maxi(most, s.active.size())
		for b: String in ["Master", "Effects", "Music", "Ambience"]:
			var i := AudioServer.get_bus_index(b)
			peak[b] = maxf(peak.get(b, -99.0), AudioServer.get_bus_peak_volume_left_db(i, 0))
	if rec:
		rec.set_recording_active(false)
		rec.get_recording().save_to_wav(o.record)
	print("HEARD ", s.count)
	print("MOODS ", moods, "  most at once ", most, "  peaks ", peak)
	var on: Array = []
	for p in s.tracks.values() + s.beds.values().map(func(b: Array) -> Node: return b[0]):
		if p.playing and p.volume_db > -60.0:
			on.append("%s %.0f dB" % [p.stream.resource_path.get_file(), p.volume_db])
	print("PLAYING ", on)
	print("MISSING ", s.missed.keys())
	quit()
