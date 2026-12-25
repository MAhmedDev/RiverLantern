class_name Sfx extends Node
## Plays synthesized sounds, quieter with distance from the camera focus.
var players: Array[AudioStreamPlayer] = []
var streams: Dictionary = {}
var music: AudioStreamPlayer
var focus := Vector2.ZERO
var volume := 0.8
var last: Dictionary = {}
var beds: Dictionary = {}       # name -> [player, how loud now, how loud it should be]: the sea and the street, which never stop, and the corner musicians
var music_vol := 0.4
var duck := 0.0                 # how far the music steps back for a corner musician, 0 to 1
var duck_to := 0.0

func _ready() -> void:
	for f: String in ["hit", "hit_big", "shoot", "tower_shot", "cast_magic", "cast_phys", "dash", "burst", "ult", "heal", "gold", "level", "kill", "death", "tower_fall", "cafe", "kick", "splat", "scooter", "miao", "squawk", "flutter", "bell", "rattle", "jackpot", "shatter", "drum", "piano", "boss", "recall", "click", "buy", "horn", "win", "lose"]:
		streams[f] = load("res://audio/%s.wav" % f)
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	var m: AudioStreamWAV = load("res://audio/music.wav")
	m.loop_mode = AudioStreamWAV.LOOP_FORWARD
	m.loop_end = int(m.get_length() * m.mix_rate)
	music.stream = m
	add_child(music)
	for f: String in ["sea", "street", "rain", "zampogna", "organetto"]:
		var s: AudioStreamWAV = load("res://audio/%s.wav" % f)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -80.0
		add_child(p)
		beds[f] = [p, 0.0, 0.0]
	surround(0.6, 0.25)

## How much of the sea and of the street can be heard here, 0 to 1.
func surround(sea: float, street: float) -> void:
	beds.sea[2] = sea * 0.34
	beds.street[2] = street * 0.30

## Somebody is playing near here: the bagpipes or the squeezebox, k is how near, 0 to 1.
func corner(tune: String, k: float) -> void:
	for f: String in ["zampogna", "organetto"]:
		beds[f][2] = k * 0.30 if f == tune else 0.0
	duck_to = k

func rain(k: float) -> void:
	beds.rain[2] = k * 0.42

func _process(dt: float) -> void:
	for f: String in beds:
		var b: Array = beds[f]
		b[1] = lerpf(b[1], b[2] * volume, 1.0 - exp(-dt * 1.5))
		var p: AudioStreamPlayer = b[0]
		if b[1] > 0.004:
			p.volume_db = linear_to_db(b[1])
			if not p.playing:
				p.play()
		elif p.playing:
			p.stop()
	if not is_equal_approx(duck, duck_to):
		duck = move_toward(lerpf(duck, duck_to, 1.0 - exp(-dt * 1.5)), duck_to, 0.0005)
		_music_level()

func _music_level() -> void:
	music.volume_db = linear_to_db(maxf(0.0001, music_vol * 0.5 * (1.0 - 0.8 * duck * minf(1.0, volume * 4.0))))

func set_levels(master: float, music_vol_: float) -> void:
	volume = master
	music_vol = music_vol_
	_music_level()
	if music_vol > 0.01 and not music.playing:
		music.play()
	elif music_vol <= 0.01:
		music.stop()

func play(n: String, gain := 1.0, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(last.get(n, -999)) < 35:
		return
	last[n] = now
	for p in players:
		if not p.playing:
			p.stream = streams[n]
			p.volume_db = linear_to_db(maxf(0.0001, gain * volume))
			p.pitch_scale = pitch * randf_range(0.95, 1.05)
			p.play()
			return

func at(n: String, pos: Vector2, gain := 1.0, pitch := 1.0) -> void:
	var g := gain * clampf(1.15 - pos.distance_to(focus) / 24.0, 0.0, 1.0)
	if g > 0.03:
		play(n, g, pitch)
