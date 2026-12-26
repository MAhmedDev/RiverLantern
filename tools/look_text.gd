extends SceneTree
## Goes through every page and panel and reports texts that lie on top of each other, leave their panel or leave the screen. Needs no screen.
## godot --headless --path . -s tools/look_text.gd -- [all=1: print every text as well] [shape=2100x900: another screen]
## Prints one TEXT line for each fault, then "TEXT good" or "TEXT n faults".
var faults := {}
var pages := 0
var texts := 0
var all := false
var shape := Vector2.ZERO

func _initialize() -> void:
	all = OS.get_cmdline_user_args().has("all=1")
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP          # 1600 x 900 even without a window
	for o in OS.get_cmdline_user_args():
		if o.begins_with("shape="):                                       # what the page measures on another screen: 21:9 is 2100x900, 16:10 is 1600x1000, 4:3 is 1600x1200
			var two := o.trim_prefix("shape=").split("x")
			root.content_scale_size = Vector2i(int(two[0]), int(two[1]))
	var main: Node = load("res://view/main.tscn").instantiate()
	main.opts = {"seed": "4"}
	root.add_child(main)
	for i in 3:
		await process_frame
	while main.menu == null:              # the portraits are taken first
		await process_frame
	var menu: Menu = main.menu
	for k: String in Heroes.DB:
		main.settings.hero = k
		await _look(menu, "menu, " + k)
	for k: String in Heroes.coming():
		menu._meet(k)
		for i in 5:
			menu._tell(i)
			await _look(menu, "menu, %s to come, %d" % [k, i])
	menu._meet("")
	for t: String in Towns.ORDER:
		menu._open(t)
		await _look(menu, "menu, heroes from " + t)
	menu._meet("")
	for t: String in Towns.ORDER + ["any"]:
		main.settings.town = t
		await _look(menu, "menu, in " + t)
	main.settings.town = "naples"
	menu.setting = true
	for i in SettingsPage.TABS.size():
		SettingsPage.tab = i
		await _look(menu, "menu, settings %d" % i)
	SettingsPage.tab = 0
	menu.setting = false
	for level: String in Menu.LEVELS:
		main.settings.enemy = level
		await _look(menu, "menu, enemies " + level)
	for k: String in Heroes.DB:
		main.settings.won[k] = 12
		menu._visit(true)
		for i in 200:
			await process_frame
			if menu.scene.swing > 0.995 and menu.scene.stall:
				break
		await _look(menu, "stall, %d painted" % main.settings.won.size())
		if main.settings.won.size() == 2:
			for q: Dictionary in menu.buttons.duplicate():
				await _look(menu, "stall, pointing", q.rect.get_center())
	for k: String in Heroes.DB:
		main.settings.hero = k
		main.start(false)
		for i in 3:
			await process_frame
		var v: MatchView = main.match_view
		var hud: Hud = v.hud
		var u := v.me
		v.intro = 0.0
		v.paused = true
		await _look(hud, "match, " + k)
		for q: Dictionary in hud.buttons.duplicate():
			await _look(hud, "match, %s, pointing" % k, q.rect.get_center())
		for z: int in SettingsPage.SIZES:                 # the panels at the edges in every size
			main.settings.hud = z
			await _look(hud, "match, %s, panels %d" % [k, z])
		main.settings.erase("hud")
		u.ranks = [5, 5, 5, 3]
		u.level = 18
		u.gold = 12345.0
		u.kills = 23
		u.deaths = 14
		u.assists = 31
		u.items.assign(["boots"] if Items.DB.has("boots") else [])
		for id: String in Items.DB:
			if u.items.size() < 6 and Items.DB[id].has("from") and not id.begins_with("boots"):
				u.items.append(id)
		v.world.recalc(u)
		for team in 2:                                    # everything a team can have at once
			v.world.siren_stacks[team] = 4
			u.toppings.assign([["mozzarella", "truffle"], ["chilli"], [], []])
			u.picks = 1
			var longest: Array = Toppings.DB.keys()
			longest.sort_custom(func(a: String, b: String) -> bool: return Toppings.DB[a].desc.length() > Toppings.DB[b].desc.length())
			u.offered = [[longest[0], 0], [longest[1], 1], [longest[2], 3]]
			v.world.coat.merge({"spot": 0, "item": "long_peel", "until": v.world.t + 60.0}, true)
			u.pos = v.world.coat_pos()
			u.brick = true
			v.world.kitchens[team].on = ["clams", "mozzarella", "anchovies"]
			v.world.kitchens[team].until = v.world.t + 90.0
			v.world.towers_down[team] = 9
			v.world.team_kills[team] = 48
			v.world.mountain_until[team] = v.world.t + 120.0
			v.world.mad_until[team] = v.world.t + 45.0
			v.world.fear_until[team] = v.world.t + 45.0
		await _look(hud, "late, " + k)
		if k == Heroes.DB.keys()[0]:                     # what hangs over the street is only drawn where it is on the screen
			var w := v.world
			w.lotto.merge({"lane": 1, "n": 22, "open": true, "by": 0, "progress": 1.0}, true)
			w.order.merge({"spot": 0, "until": w.t + 60.0}, true)
			w.cafes[0].merge({"team": 0, "paid": 0, "cups": 1}, true)
			for at: Vector2 in [w.map.lotto_spots[1], w.map.order_spots[0], w.cafes[0].pos, w.coat_pos(), v.dens.list[0].at]:
				v.locked = false
				v.focus = at + Vector2(1.5, 0.5)
				for i in 3:
					await process_frame
				if not Rect2(Vector2.ZERO, hud.size).has_point(v.screen_of(at)):
					_fault("not on the screen", str(at), "", "over the street")
			v.locked = true
		hud.shop_open = true
		for t in 6:                                      # the first page, everything, and four of the signs
			hud.shop_tab = mini(t, 1)
			hud.shop_filter = ["", "", "ad", "ap", "armor", "hp"][t]
			hud.shop_pick = ["", "long_peel", "red_horn", "boots", "drain_cover", "tomato"][t]
			for home: bool in [true, false]:
				u.pos = v.world.spawn_of(u) if v.world.has_method("spawn_of") else (u.pos if home else Vector2(80, 50))
				u.pos = u.pos if home else Vector2(80, 50)
				await _look(hud, "shop %d, %s%s" % [t, k, "" if home else ", away"])
				if home:
					u.pos = v.world.map.fountain[u.team] if "fountain" in v.world.map else u.pos
			if k == "carmela":
				for q: Dictionary in hud.buttons.duplicate():
					await _look(hud, "shop %d, pointing" % t, q.rect.get_center())
		var rival: Unit = v.world.heroes.filter(func(x: Unit) -> bool: return x.team != u.team)[0]
		for n in 3:                                      # who felled whom, beside the open shop and the news
			hud.feed.append({"u": u, "by": u, "v": rival, "n": 4, "t": 0.0})
		await _look(hud, "shop, news, " + k)
		hud.feed.clear()
		hud.shop_open = false
		u.alive = false                                  # the card for somebody who has fallen: the longest names, and everything that can hurt
		u.respawn_at = v.world.t + 58.0
		for one: Array in [["", -1, 1, 3021.0], [k, 0, 3, 2875.0], ["pasquale", 0, 1, 1204.0], ["concetta", 0, -1, 1100.0], ["", 0, -1, 40.0]]:
			hud.hurts.append([v.world.t, one[0], one[1], one[2], one[3]])
		var foe: Unit = v.world.heroes.filter(func(x: Unit) -> bool: return x.team != u.team)[0]
		hud._sum_up(foe)
		await _look(hud, "fallen, " + k)
		await _look(hud, "fallen, pointing, " + k, Vector2(hud.size.x * 0.5 - 40, 155))
		u.alive = true
		hud.show_board = true
		hud.hints.now = "topping"                         # a first-time tip must not lie on the scores
		hud.hints.age = 1.0
		await _look(hud, "scores, " + k)
		hud.hints.now = ""
		hud.show_board = false
		hud.escape()
		for i in SettingsPage.TABS.size():
			SettingsPage.tab = i
			await _look(hud, "settings %d, %s" % [i, k])
		SettingsPage.tab = 0
		hud.escape()
		for won: bool in [true, false]:
			v.world.winner = 0 if won else 1
			hud.show_result(won)
			hud.curtain = 0.0
			v.paper.write(v.world)
			hud.scores = false
			await _look(hud, "paper, %s, %s" % [k, "won" if won else "lost"])
			hud.scores = true
			await _look(hud, "end, %s, %s" % [k, "won" if won else "lost"])
		if k == "concetta":                               # a very eventful evening, in sixteen editions
			for many: Dictionary in [v.paper.runs, v.paper.bumps, v.paper.cups]:
				many[u.id] = 28
			v.paper.cold.assign([{"t": 3599.0, "team": 0, "name": "kitchen oven"}])
			v.paper.draws.assign([22])
			v.paper.first = {"u": u, "v": u, "t": 3599.0}
			v.paper.songs = [28, 0]
			v.paper.mountains = [28, 0]
			hud.painted = true
			hud.scores = false
			for i in 16:
				v.world.tick += 1
				v.paper.purse.assign([0.0, [-88888.0, 0.0][i % 2], 500.0 * i])
				v.paper.write(v.world)
				await _look(hud, "paper, edition %d" % i)
			hud.painted = false
			hud.scores = true
		if k == "concetta":                               # every honour there is, with the longest name and a long evening behind it
			for i in range(0, Hud.PRIZES.size(), 3):
				hud.prizes.assign(Hud.PRIZES.slice(i, i + 3).map(func(q: Array) -> Dictionary: return {"u": u, "title": q[0], "why": u.name + ": " + q[1] % (88888 if q[2] == "dmg_heroes" else 288)}))
				await _look(hud, "end, honours %d" % i)
		main.leave()
		for i in 3:
			await process_frame
	main.settings.hero = "carmela"                       # practice, with everybody stepping in once
	main.start(false, true)
	for i in 3:
		await process_frame
	var yard: MatchView = main.match_view
	yard.paused = true
	for k: String in Heroes.DB:
		yard.swap(k)
		yard.world.yard.raise(18)
		yard.world.yard.dealt = 88888.0
		yard.world.yard.since = 0.0
		yard.world.yard.last = 59.9
		yard.world.yard.fierce = not yard.world.yard.fierce
		for i in 2:
			await process_frame
		await _look(yard.hud, "practice, " + k)
	main.leave()
	print("TEXT looked at %d pages and %d texts of %s" % [pages, texts, shape])
	print("TEXT good" if faults.is_empty() else "TEXT %d faults" % faults.size())
	quit(0 if faults.is_empty() else 1)

## Draws the page once and compares everything written on it.
func _look(ui: Ui, page: String, at := Vector2(-50, -50)) -> void:
	Ui.finger = at
	if ui is Hud:
		ui.news.assign([{"s": "Margherita drew 22: quick hands and quicker feet for 30 seconds", "c": Color.WHITE, "t": 1.0, "dur": 9.0, "since": 0.0}])
		ui.quick = {"s": "%s drank the coffee you paid for" % "Nonna Concetta", "c": Color.WHITE, "t": 0.0, "dur": 9.0}
		ui.numbers.clear()
		ui.chat_lines.clear()
	Ui.noted.clear()
	Ui.spying = true
	ui.queue_redraw()
	await process_frame
	Ui.spying = false
	var mine := Ui.noted.filter(func(t: Array) -> bool: return t[0] == ui)
	pages += 1
	shape = ui.size
	texts += mine.size()
	var screen := Rect2(Vector2.ZERO, ui.size).grow(1)
	for i in mine.size():
		var r: Rect2 = mine[i][1]
		if all:
			print(page, " ", r, " ", mine[i][2])
		if not screen.encloses(r):
			_fault("off the screen", mine[i][2], "", page)
		var inside: Rect2 = mine[i][3]
		if inside.size.x > 0.0 and r.end.x > inside.end.x + 1.0:
			_fault("runs out of its panel by %d" % int(r.end.x - inside.end.x), mine[i][2], "", page)
		if inside.size.y > 0.0 and r.end.y > inside.end.y + 1.0:
			_fault("runs out of its panel at the bottom by %d" % int(r.end.y - inside.end.y), mine[i][2], "", page)
		for j in range(i + 1, mine.size()):
			var o: Rect2 = r.intersection(mine[j][1])
			if o.get_area() > 0.10 * minf(r.get_area(), mine[j][1].get_area()) and (mine[i][2] != mine[j][2] or r.position.distance_to(mine[j][1].position) > 3.0):
				_fault("on top of", mine[i][2], mine[j][2], page)

func _fault(what: String, a: String, b: String, page: String) -> void:
	var key := "%s | %s | %s" % [what.left(12), a.left(40), b.left(40)]
	if not faults.has(key):
		faults[key] = page
		print("TEXT \"%s\" %s %s   (%s)" % [a.left(60).replace("\n", " "), what, "\"%s\"" % b.left(60).replace("\n", " ") if b != "" else "", page])
