class_name Game extends RefCounted
## The one place that holds the game's title and the names of its world. The title is also in project.godot.
const TITLE := "RiverRivals"
const TAGLINE := "Two pizzerias. One Naples. Put out their oven before they put out yours."
const TEAM := ["Margherita", "Marinara"]
const TEAM_COLOR := [Color(0.24, 0.86, 0.62), Color(1.0, 0.40, 0.20)]
## Who is who: you, a friend, a foe. Green and red are the pair that players with red-green colour blindness tell apart worst, so there are
## three others to choose from the pause menu: at least 46 apart (CIELAB) for every kind of colour blindness, and 34 from the paving. The usual
## ones come down to 19.
const APART := [Color(1.0, 0.95, 0.45), Color(0.20, 0.50, 1.0), Color(0.80, 0.10, 0.0)]
static var apart := false

static func you(usual: Color) -> Color: return Color(APART[0], usual.a) if apart else usual
static func friend(usual: Color) -> Color: return Color(APART[1], usual.a) if apart else usual
static func foe(usual: Color) -> Color: return Color(APART[2], usual.a) if apart else usual
const NEUTRAL := Color(1.0, 0.86, 0.50)
const CORE := "Great Oven"
