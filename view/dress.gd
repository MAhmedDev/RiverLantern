class_name Dress
## What a city looks like, by the names in Towns: its water, its light, who builds its houses, and its own versions of the shaders.
##
## beyond  rivers that run on where nobody can walk: [points, half their width]
## water   the sheets of water that lie under it all, as boxes on the map
## bay     Naples only: open sea south of the bottom lane

const OF := {
	"naples": {"bay": true, "beyond": [], "water": [Rect2(67, 6, 26, 91), Rect2(-40, 95, 240, 46)]},
	"iquitos": {"bay": true, "beyond": [[[Vector2(80, 10), Vector2(80, 4), Vector2(76, -8), Vector2(84, -22), Vector2(80, -40)], 4.0]],
		"water": [Rect2(52, -40, 56, 137), Rect2(-40, 95, 240, 46)]},
	"kinshasa": {"bay": false, "beyond": [
			[[Vector2(20, 27.6), Vector2(10, 25), Vector2(0, 26), Vector2(-14, 22), Vector2(-40, 24)], 4.6], [[Vector2(140, 27.6), Vector2(150, 25), Vector2(160, 26), Vector2(174, 22), Vector2(200, 24)], 4.6]],
		"water": [Rect2(-40, 12, 240, 34)]},
}

static var _shaders := {}

## The shader of that name as this city needs it: the same file with TOWN_IQUITOS or TOWN_KINSHASA defined. Naples uses the file as it is.
static func shader(file: String, town: String) -> Shader:
	var whole: Shader = load("res://view/%s.gdshader" % file)
	if town == "naples":
		return whole
	var key := file + "|" + town
	if not _shaders.has(key):
		var s := Shader.new()
		var cut := whole.code.find("\n") + 1          # after shader_type, which has to come first
		s.code = whole.code.insert(cut, "#define TOWN_%s\n" % town.to_upper())
		_shaders[key] = s
	return _shaders[key]

static func city(_town: String) -> City:
	return City.new()
