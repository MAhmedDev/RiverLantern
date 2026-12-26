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

static func city(town: String) -> City:
	match town:
		"iquitos": return CityIquitos.new()
		"kinshasa": return CityKinshasa.new()
	return City.new()

## The trees that grow there: name -> [the tree, its shadow, its colour]. bark, leaf and the leaf for shadows come from Scenery.
static func plants(town: String, bark: Material, leaf: Material, shade: Material) -> Dictionary:
	var out := {}
	if town == "naples":
		for t: Array in [["orange", Color(0.20, 0.42, 0.10)], ["pine", Color(0.17, 0.32, 0.12)], ["cypress", Color(0.10, 0.24, 0.11)]]:
			var pair := []
			for l: Material in [leaf, shade]:
				match t[0]:
					"orange": pair.append(Scenery.tree_mesh(2, 2.7, 1.15, bark, l, l == shade))
					"pine": pair.append(Scenery.umbrella_mesh(3, 5.6, 2.5, bark, l))
					"cypress": pair.append(Scenery.cypress_mesh(4, 4.6, 0.62, bark, l))
			out[t[0]] = pair + [t[1]]
		return out
	out["palm"] = [Plants.palm(5, 4.3, 1.75, bark, leaf), Plants.palm(5, 4.3, 1.75, bark, shade, true), Color(0.11, 0.30, 0.045)]
	out["banana"] = [Plants.banana(7, 1.7, bark, leaf), Plants.banana(7, 1.7, bark, shade), Color(0.17, 0.41, 0.050)]
	out["flame"] = [Scenery.umbrella_mesh(6, 3.5, 1.75, bark, leaf), Scenery.umbrella_mesh(6, 3.5, 1.75, bark, shade), Color(0.74, 0.17, 0.035)]
	out["crown"] = [Plants.crown(11, 3.1, bark, leaf), Plants.crown(11, 3.1, bark, shade, true), Color(0.15, 0.33, 0.09)]
	out["mango"] = [Scenery.tree_mesh(9, 3.7, 1.75, bark, leaf), Scenery.tree_mesh(9, 3.7, 1.75, bark, shade, true), Color(0.17, 0.36, 0.11)]
	return out

## Colours laid over the sun and over the light from the sky.
static func light(town: String) -> Array:
	return {"naples": [Color.WHITE, Color.WHITE], "iquitos": [Color(1.0, 1.02, 0.88), Color(0.98, 1.10, 0.86)], "kinshasa": [Color(1.02, 0.99, 0.90), Color(0.98, 1.04, 1.02)]}[town]
