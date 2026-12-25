class_name Gazette extends RefCounted
## Tomorrow's paper. It listens while a match is played, and when an oven has gone cold it writes a front page about what really happened:
## a headline, a photograph, three short stories and how the evening went. Nothing here touches the match itself.

const NAME := "The Evening Crust"
const PAPER := Color(0.925, 0.885, 0.785)
const INK := Color(0.13, 0.11, 0.11)
const FAINT := Color(0.36, 0.32, 0.29)
const SIDE := [Color(0.10, 0.44, 0.28), Color(0.76, 0.22, 0.10)]
const SIZE := Vector2(800, 800)
const EVERY := 15.0                       # seconds between two looks at the purses
const SMALL_ADS := [
	"LOST: one shoe, by the scooters. Please return the other foot as well.",
	"FOR SALE: umbrella, used once. Reason for sale: it was August.",
	"WANTED: somebody to tell my neighbour that nine is too early for the mandolin.",
	"TO LET: balcony with a view of another balcony. Conversation included.",
	"FOUND: a cat. It has found us, rather. It says it is staying.",
	"LESSONS in speaking with the hands. No talking, please.",
	"SWAP: eleven lemons for one aunt's recipe. The aunt must not know.",
	"NOTICE: the basket is for bread. Will whoever sent up the tortoise please collect it.",
	"APOLOGY: yesterday we printed that pineapple is a topping. The writer has been spoken to.",
	"WANTED: quiet flat above a pizzeria. We know. We are asking anyway."]

var purse: Array[float] = [0.0]           # how much further ahead Margherita's purses are, every EVERY seconds
var cold: Array[Dictionary] = []          # ovens put out: {t, team: who lost it, name}
var songs := [0, 0]
var mountains := [0, 0]
var runs := {}                            # hero id -> pizzas brought to the boat
var draws: Array[int] = []                # numbers that came up
var bumps := {}
var cups := {}
var first: Dictionary = {}                # the first to be sent home: {u, v, t}
var photo: ImageTexture
var page: Dictionary = {}

## Call after every step, before the events are cleared.
func listen(w: World) -> void:
	if w.t >= purse.size() * EVERY:
		var d := 0.0
		for h in w.heroes:
			d += h.gold_earned if h.team == 0 else -h.gold_earned
		purse.append(d)
	for e in w.events:
		match e.t:
			"tower": cold.append({"t": w.t, "team": e.v.team, "name": e.v.name})
			"objective": (songs if e.key == "siren" else mountains)[e.team] += 1
			"order_done": runs[e.u.id] = int(runs.get(e.u.id, 0)) + 1
			"lotto_won": draws.append(int(e.n))
			"bonk":
				if e.u.kind == Unit.Kind.HERO:
					bumps[e.u.id] = int(bumps.get(e.u.id, 0)) + 1
			"coffee": cups[e.u.id] = int(cups.get(e.u.id, 0)) + 1
			"kill":
				if first.is_empty() and e.u:
					first = {"u": e.u, "v": e.v, "t": w.t}

## The photograph: what the camera sees now, cut to the picture on the page, without its colours.
func snap(seen: Image) -> void:
	if seen == null or seen.is_empty():
		return
	var want := 470.0 / 290.0
	var h := int(seen.get_height() * 0.86)
	var w := mini(int(h * want), seen.get_width())
	@warning_ignore("integer_division")
	var cut := seen.get_region(Rect2i((seen.get_width() - w) / 2, (seen.get_height() - h) / 2, w, h))
	cut.resize(940, 580, Image.INTERPOLATE_BILINEAR)
	cut.convert(Image.FORMAT_RGB8)
	cut.adjust_bcs(1.12, 1.25, 0.0)
	cut.convert(Image.FORMAT_L8)
	photo = ImageTexture.create_from_image(cut)

static func clock(t: float) -> String:
	return "%d:%02d" % [int(t / 60.0), int(t) % 60]

static func times(n: int) -> String:
	return ["never", "once", "twice", "three times", "four times", "five times"][n] if n < 6 else "%d times" % n

static func _most(d: Dictionary) -> Array:
	var out := [-1, 0]
	for k: int in d:
		if int(d[k]) > int(out[1]):
			out = [k, int(d[k])]
	return out

## Writes the front page. Always the same one for the same match.
func write(w: World) -> Dictionary:
	var a := maxi(w.winner, 0)
	var b := 1 - a
	var won: String = Game.TEAM[a]
	var lost: String = Game.TEAM[b]
	var luck := absi(hash([w.tick, w.team_kills[0], w.team_kills[1], w.heroes[0].key]))
	var lost_ovens := [0, 0]
	for c in cold:
		lost_ovens[c.team] += 1
	var worst := 0.0                      # how far behind the winners ever were, and when
	var worst_at := 0.0
	for i in purse.size():
		var d: float = purse[i] * (1.0 if a == 0 else -1.0)
		if d < worst:
			worst = d
			worst_at = i * EVERY
	var end: float = purse[-1] * (1.0 if a == 0 else -1.0)
	var minutes := int(w.t / 60.0)
	var fewer: bool = w.team_kills[a] < w.team_kills[b]
	var plain := (luck >> 3) % 4
	var head: String = ["%s'S OVEN GOES COLD", "%s LEFT WITH COLD DOUGH", "NO PIZZA AT %s'S TONIGHT", "WHO PUT OUT %s'S OVEN?"][plain] % lost.to_upper()
	var sub: String = ["%s celebrate after %d minutes. Neighbours ask them to do it more quietly.", "%s needed %d minutes and, they say, no help from anybody's uncle.", "%s take the evening in %d minutes and the credit for much longer.", "%s did, after %d minutes, and have been telling everybody since."][plain] % [won, minutes]
	if worst < -2500.0:
		head = ["COLD DOUGH, HOT FINISH", "LEFT FOR BURNT, THEN ROSE"][luck % 2]
		sub = "%s were %d gold behind at %s. Nobody had told them it was over." % [won, int(-worst), clock(worst_at)]
	elif minutes >= 28:
		head = "LONGER THAN SUNDAY LUNCH"
		sub = "%s need %d minutes for one oven. Several grandmothers had gone to bed." % [won, minutes]
	elif lost_ovens[a] == 0:
		head = "NOT A SINGLE OVEN LOST"
		sub = "%s come home with every fire burning. %s would rather not talk about it." % [won, lost]
	elif fewer:
		head = ["FEWER FIGHTS, MORE PIZZA", "THEY FOUGHT, WE COOKED"][luck % 2]
		sub = "%s win the oven, %s win the arguing, %d to %d." % [won, lost, w.team_kills[b], w.team_kills[a]]
	elif absf(end) < 1500.0:
		head = "WON BY A CRUST"
		sub = "Only %d gold between two kitchens when %s's Great Oven went out." % [int(absf(end)), lost]
	elif w.team_kills[a] >= w.team_kills[b] * 2 + 6:
		head = "%s SENT HOME TO BED" % lost.to_upper()
		sub = "%d to %d in the streets, and then the oven. A long walk back." % [w.team_kills[a], w.team_kills[b]]
	var stars := w.heroes.filter(func(h: Unit) -> bool: return h.team == a)
	stars.sort_custom(func(p: Unit, q: Unit) -> bool: return p.kills * 3 + p.assists * 2 - p.deaths > q.kills * 3 + q.assists * 2 - q.deaths)
	var star: Unit = stars[0]
	var lead := "The Great Oven of %s went out at %s. Smoke was seen as far as the harbour" % [lost, clock(w.t)]
	if star.kills + star.assists > 0:
		lead += ", and so was %s, who had a part in %d of the evening's %d quarrels and was %s." % [star.name, star.kills + star.assists, w.team_kills[a], "sent home " + times(star.deaths) if star.deaths else "not sent home once"]
	else:
		lead += ". Nobody on the winning side had so much as raised their voice."
	if not cold.is_empty():
		lead += "\n\nThe trouble began at %s, when %s's %s was put out." % [clock(cold[0].t), Game.TEAM[cold[0].team], cold[0].name]
	lead += "\n\n" + ["Asked for a comment, %s's cook moved one hand up and down for some time.", "%s blame the wood, the wind and the referee. There is no referee.", "%s will light it again in the morning. They always do."][(luck >> 6) % 3] % lost
	page = {"head": head, "sub": sub, "lead": lead, "caption": "The scene at %s. %s are the ones dancing." % [clock(w.t), won], "ad": SMALL_ADS[luck % SMALL_ADS.size()], "stories": _stories(w, luck), "end": w.t}
	return page

## Three short ones: about this evening if anything happened, the usual only when there is nothing else.
func _stories(w: World, luck: int) -> Array[Array]:
	var out: Array[Array] = []
	var other := (luck >> 4) % 2 == 0
	var run := _most(runs)
	var u: Unit = w.by_id.get(run[0])
	if u:
		out.append(["Still hot on arrival", ("%s ran a pizza down to the boat %s. The rower left a tip and most of the crust." if other else "%s brought supper to the boat %s. The rower says the box was a little out of breath.") % [u.name, times(run[1])]])
	var bump := _most(bumps)
	u = w.by_id.get(bump[0])
	if u and bump[1] >= 2:
		out.append(["Scooters win again", ("%s met them %s in one evening. The scooters say they sounded the horn." if other else "%s was knocked aside %s. The white dashed lines, we remind readers, mean something.") % [u.name, times(bump[1])]])
	if mountains[0] + mountains[1] > 0:
		out.append(["Mountain sent home", ("%s asked it to leave. It left, but the plates went on shaking for a while." if other else "%s climbed all over it until it lay down again. It may be back.") % Game.TEAM[0 if mountains[0] >= mountains[1] else 1]])
	if not draws.is_empty():
		var n := draws[-1]
		out.append(["Tonight's number: %d" % n, ("It means %s, says the dream book. Half the street now claims to have dreamt it." if other else "In the dream book that is %s. The crier asks people to stop kissing the table.") % Lines.NUMBERS[n][0]])
	if songs[0] + songs[1] > 0:
		var s := 0 if songs[0] >= songs[1] else 1
		out.append(["Song in the harbour", ("%s sang for %s %s. Fishermen report very calm fish." if other else "%s sang for %s %s. Windows were opened, for once without shouting.") % [Game.SIREN, Game.TEAM[s], times(songs[s])]])
	var cup := _most(cups)
	u = w.by_id.get(cup[0])
	if u and cup[1] >= 4:
		out.append(["Wide awake", "%s drank %d coffees and has since repainted the kitchen." % [u.name, cup[1]]])
	if not first.is_empty():
		out.append(["First words", "It took until %s for somebody to go too far. It was %s, and %s went home to think about it." % [clock(first.t), first.u.name, first.v.name]])
	while out.size() > 3:                 # not the same three every night
		out.remove_at(luck % out.size())
		luck = absi(hash(luck))
	out.append(["The weather", ["Warm, with a smell of basil.", "Clear. The mountain is smoking, but only a little.", "Fine for washing. The sheets are out already."][luck % 3]])
	out.append(["Kitchen news", "Both sides say they will be open tomorrow, and that the other side's dough is too thick."])
	out.append(["Tortoise", "Still on the balcony. Enquire within."])
	return out.slice(0, 3)

## Draws the page with its top left corner at p.
func draw(ui: Ui, p: Vector2, number: int, late: String) -> void:
	if page.is_empty():
		return
	var r := Rect2(p, SIZE)
	if Ui.spying:
		ui.frames.append(r)
	ui.panels.append(r)
	ui.draw_rect(Rect2(p + Vector2(9, 11), SIZE), Color(0, 0, 0, 0.35))
	ui.draw_rect(r, PAPER)
	for i in 3:                           # where it was folded
		ui.draw_rect(Rect2(p + Vector2(0, 398 + i), Vector2(800, 1)), Color(0.3, 0.2, 0.1, [0.05, 0.13, 0.04][i]))
	ui.draw_polygon(PackedVector2Array([p, p + Vector2(800, 0), p + Vector2(800, 399), p + Vector2(0, 399)]), PackedColorArray([Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.04), Color(0.4, 0.25, 0.1, 0.10), Color(0.4, 0.25, 0.1, 0.05)]))
	ui.txt(p + Vector2(400, 61), NAME, 46, INK, 1, ui.serif, 0)
	ui.txt(p + Vector2(24, 34), "One coffee", 12, FAINT, 0, null, 0)
	ui.txt(p + Vector2(24, 50), "Two if you read it here", 11, FAINT, 0, null, 0)
	ui.txt(p + Vector2(776, 34), "Late edition", 12, FAINT, 2, null, 0)
	ui.txt(p + Vector2(776, 50), "No. %d" % number, 11, FAINT, 2, null, 0)
	_rule(ui, p, 76, 2.5)
	var d := Time.get_date_dict_from_system()
	ui.txt(p + Vector2(400, 92), "Naples, %s %d %s" % [["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][d.weekday], d.day, ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][d.month - 1]], 12, FAINT, 1, null, 0)
	_rule(ui, p, 99, 1.5)
	ui.txt(p + Vector2(400, 150), page.head, _fit(ui, page.head, 752, 48, ui.serif), INK, 1, ui.serif, 0)
	ui.txt(p + Vector2(400, 178), page.sub, _fit(ui, page.sub, 752, 16, ui.font), FAINT, 1, null, 0)
	var pic := Rect2(p + Vector2(24, 194), Vector2(470, 290))
	ui.draw_rect(pic, Color(0.55, 0.50, 0.43))
	if photo:
		ui.draw_texture_rect(photo, pic, false, Color(0.96, 0.91, 0.81))
	else:
		ui.pizza(pic.get_center(), 110.0)
	ui.draw_rect(pic, INK, false, 1.5)
	ui.txt(p + Vector2(24, 501), page.caption, _fit(ui, page.caption, 470, 12, ui.font), FAINT, 0, null, 0)
	ui.wrap_text(p + Vector2(512, 208), page.lead, 264, 15, INK)
	_rule(ui, p, 514, 1.5)
	for i in page.stories.size():
		var q := p + Vector2(24 + i * 256, 538)
		if i > 0:
			ui.draw_rect(Rect2(q + Vector2(-9, -14), Vector2(1.5, 104)), Color(INK, 0.4))
		ui.txt(q, page.stories[i][0], _fit(ui, page.stories[i][0], 236, 18, ui.serif), INK, 0, ui.serif, 0)
		ui.wrap_text(q + Vector2(0, 21), page.stories[i][1], 236, 13, INK)
	_rule(ui, p, 640, 1.5)
	_evening(ui, Rect2(p + Vector2(24, 668), Vector2(752, 76)))
	_rule(ui, p, 762, 1.5)
	var last: String = late if late != "" else page.ad
	ui.txt(p + Vector2(400, 784), last, _fit(ui, last, 752, 13, ui.font), INK, 1, null, 0)

func _rule(ui: Ui, p: Vector2, y: float, thick: float) -> void:
	ui.draw_rect(Rect2(p + Vector2(24, y), Vector2(752, thick)), INK)

func _fit(_ui: Ui, s: String, width: float, big: int, f: Font) -> int:
	while big > 10 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > width:
		big -= 1
	return big

## Whose purses were fuller, minute by minute, and when each oven went out.
func _evening(ui: Ui, r: Rect2) -> void:
	ui.txt(r.position + Vector2(0, -10), "How the evening went", 13, INK, 0, ui.serif, 0)
	var most := 0.0
	for d in purse:
		most = maxf(most, absf(d))
	var top := maxf(most, 1000.0)
	ui.txt(r.position + Vector2(752, -10), "Whose purses were fuller, at most by %d gold. Dots: ovens put out." % int(most), 11, FAINT, 2, null, 0)
	var mid := r.position.y + r.size.y * 0.5
	var end := maxf(float(page.end), 1.0)
	var half := r.size.y * 0.5 - 8.0
	for i in range(1, purse.size()):
		var x0 := r.position.x + r.size.x * (i - 1) * EVERY / end
		var x1 := r.position.x + r.size.x * minf(i * EVERY / end, 1.0)
		var d := (purse[i - 1] + purse[i]) * 0.5
		ui.draw_rect(Rect2(x0, mid - maxf(d, 0.0) / top * half, x1 - x0 + 0.5, absf(d) / top * half), SIDE[0 if d > 0.0 else 1])
	ui.draw_rect(Rect2(r.position.x, mid - 0.75, r.size.x, 1.5), INK)
	for m in range(5, int(end / 60.0) + 1, 5):
		var x := r.position.x + r.size.x * m * 60.0 / end
		ui.draw_rect(Rect2(x, r.position.y, 1.5, r.size.y), Color(INK, 0.16))
	for c in cold:                        # on the side of whoever put it out
		var q := Vector2(r.position.x + r.size.x * float(c.t) / end, r.position.y + 3.0 if c.team == 1 else r.end.y - 3.0)
		ui.draw_circle(q, 4.0, INK)
		ui.draw_circle(q, 2.8, SIDE[1 - c.team])
