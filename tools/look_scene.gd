extends SceneTree
## Stages a moment in the real match and films it: -- out=/dir act=crowd|melee|hover hero=pasquale [zoom=22] [shots=1] [every=2] [from=0]
var o := {"out": "", "act": "crowd", "hero": "pasquale", "shots": "1", "every": "2", "from": "20", "zoom": "22"}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		o[kv[0]] = kv[1]
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	while main.match_view == null or main.match_view.hud == null or main.match_view.cam == null:
		await process_frame
	var g: MatchView = main.match_view
	g.hud.shop_open = false
	g.zoom = float(o.zoom)
	var w := g.world
	var me := g.me
	w.brains[0].bots.clear()
	w.brains[1].bots.clear()
	var at := Vector2(74, 50)
	var foe: Unit
	var i := 0
	for h in w.heroes:
		h.level = 8
		if h == me: continue
		if h.team != me.team and foe == null: foe = h
		var a := i * TAU / 9.0
		h.pos = at + (Vector2(cos(a), sin(a) * 0.8) * (0.5 + 0.35 * (i % 3)) if o.act == "crowd" else Vector2(40, 0))
		h.prev = h.pos
		h.facing = Vector2(-cos(a), -sin(a))
		i += 1
	me.pos = at
	me.prev = at
	if o.act != "crowd":
		foe.pos = at + Vector2(1.5, 0.2)
		foe.prev = foe.pos
		foe.facing = Vector2.LEFT
	g.focus = at
	w.cmd_stop(me)
	for f in 40: await process_frame
	if o.act == "melee": w.cmd_attack(me, foe)
	if o.act == "hover":
		var m := InputEventMouseMotion.new()
		m.position = g.screen_of(foe.pos, 1.0)
		root.warp_mouse(m.position)
		Input.parse_input_event(m)
		if o.has("click"): g._mouse(_button(m.position))
	for f in int(o.from): await process_frame
	for s in int(o.shots):
		for f in int(o.every) if s > 0 else 0: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%02d.png" % [o.out, s])
	quit()
func _button(p: Vector2) -> InputEventMouseButton:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_RIGHT
	b.pressed = true
	b.position = p
	return b
