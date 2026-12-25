class_name Rig extends Node3D
## Animates a sculpted hero. There are no recorded clips. A foot that touches the ground stays where it was put down in the
## world until it is lifted, whatever the body does; legs and hands are solved to reach. Attacks and casts move through a few
## poses timed to the real wind-up. Weight, cloth and hair hang on springs. STYLE and STRIKES give each hero a manner.
## Axes: +X forward, +Y up, +Z right. Rotating a hanging limb by +Z angle swings it forward.

## hold: how the weapon is carried. stride: ground covered by one full cycle, in leg lengths. duty: share of it a foot is down.
## bounce, sway (side to side), lean (degrees forward at a run), twist (hips), lift (how high feet swing), wide (stance width),
## toe (feet turned out), front and back (where the feet stand at rest), crouch, fall (how the hero dies), dash (how it dashes).
const STYLE := {
	"gennaro": {"hold": "heavy", "stride": 2.45, "duty": 0.50, "bounce": 0.050, "sway": 0.055, "lean": 9.0, "twist": 8.0, "lift": 0.24, "wide": 1.20, "toe": 16.0, "front": 0.13, "back": -0.13, "crouch": 0.035, "fall": "kneel", "dash": "charge"},
	"concetta": {"hold": "heavy", "stride": 2.65, "duty": 0.43, "bounce": 0.040, "sway": 0.030, "lean": 15.0, "twist": 12.0, "lift": 0.30, "wide": 1.25, "toe": 14.0, "front": 0.17, "back": -0.14, "crouch": 0.03, "fall": "front", "dash": "charge"},
	"pulcinella": {"hold": "heavy", "stride": 1.95, "duty": 0.52, "bounce": 0.040, "sway": 0.075, "lean": 5.0, "twist": 6.0, "lift": 0.11, "wide": 1.10, "toe": 20.0, "front": 0.09, "back": -0.10, "crouch": 0.02, "fall": "sit", "dash": "charge"},
	"nunzia": {"hold": "knives", "stride": 3.05, "duty": 0.35, "bounce": 0.035, "sway": 0.012, "lean": 30.0, "twist": 13.0, "lift": 0.36, "wide": 1.45, "toe": 14.0, "front": 0.20, "back": -0.16, "crouch": 0.045, "fall": "back", "dash": "ride"},
	"fiammetta": {"hold": "wand", "stride": 1.80, "duty": 0.54, "bounce": 0.006, "sway": 0.018, "lean": 9.0, "twist": 5.0, "lift": 0.10, "wide": 0.90, "toe": 6.0, "front": 0.06, "back": -0.06, "crouch": 0.0, "fall": "sink", "dash": "glide"},
	"pasquale": {"hold": "staff", "stride": 2.10, "duty": 0.46, "bounce": 0.028, "sway": 0.014, "lean": 3.0, "twist": 11.0, "lift": 0.21, "wide": 0.85, "toe": 18.0, "front": 0.08, "back": -0.07, "crouch": 0.0, "fall": "plank", "dash": "glide"},
	"rosaria": {"hold": "staff", "stride": 1.95, "duty": 0.46, "bounce": 0.026, "sway": 0.022, "lean": 12.0, "twist": 9.0, "lift": 0.20, "wide": 1.00, "toe": 8.0, "front": 0.10, "back": -0.09, "crouch": 0.02, "fall": "kneel", "dash": "glide"},
	"carmela": {"hold": "kick", "stride": 2.80, "duty": 0.38, "bounce": 0.036, "sway": 0.016, "lean": 22.0, "twist": 12.0, "lift": 0.34, "wide": 1.25, "toe": 14.0, "front": 0.17, "back": -0.14, "crouch": 0.02, "fall": "back", "dash": "hop"},
	"gaetano": {"hold": "aim", "stride": 2.25, "duty": 0.47, "bounce": 0.046, "sway": 0.050, "lean": 11.0, "twist": 9.0, "lift": 0.24, "wide": 1.25, "toe": 26.0, "front": 0.11, "back": -0.12, "crouch": 0.05, "fall": "front", "dash": "charge"},
	"ciuccio": {"hold": "beast", "stride": 2.55, "duty": 0.46, "bounce": 0.035, "sway": 0.0, "lean": 0.0, "twist": 0.0, "lift": 0.24, "wide": 1.0, "toe": 0.0, "front": 0.0, "back": 0.0, "crouch": 0.0, "fall": "side", "dash": "gallop"},
	"totonno": {"hold": "heavy", "stride": 2.30, "duty": 0.50, "bounce": 0.055, "sway": 0.065, "lean": 14.0, "twist": 9.0, "lift": 0.26, "wide": 1.25, "toe": 20.0, "front": 0.14, "back": -0.14, "crouch": 0.05, "fall": "front", "dash": "charge"},
	"munaciello": {"hold": "knives", "stride": 2.70, "duty": 0.36, "bounce": 0.060, "sway": 0.030, "lean": 26.0, "twist": 16.0, "lift": 0.34, "wide": 1.35, "toe": 24.0, "front": 0.12, "back": -0.12, "crouch": 0.05, "fall": "sink", "dash": "pounce"},
	"assunta": {"hold": "staff", "stride": 1.75, "duty": 0.52, "bounce": 0.022, "sway": 0.045, "lean": 8.0, "twist": 12.0, "lift": 0.14, "wide": 1.05, "toe": 12.0, "front": 0.08, "back": -0.08, "crouch": 0.02, "fall": "kneel", "dash": "glide"},
	"mimi": {"hold": "aim", "stride": 2.55, "duty": 0.42, "bounce": 0.050, "sway": 0.022, "lean": 12.0, "twist": 14.0, "lift": 0.30, "wide": 1.15, "toe": 20.0, "front": 0.14, "back": -0.12, "crouch": 0.02, "fall": "back", "dash": "hop"},
	"sasa": {"hold": "staff", "stride": 2.15, "duty": 0.46, "bounce": 0.048, "sway": 0.040, "lean": 9.0, "twist": 10.0, "lift": 0.24, "wide": 1.10, "toe": 18.0, "front": 0.10, "back": -0.10, "crouch": 0.03, "fall": "sit", "dash": "glide"},
}
## Heroes who carry their things the way another one does.
const LIKE := {"totonno": "concetta", "munaciello": "nunzia", "assunta": "pasquale", "mimi": "gaetano", "sasa": "rosaria"}

## One pose of the upper body. Arms: x closes the arm to the body, z swings it forward, e bends the elbow (r right, l left).
## pz, py: weapon pitch and heading. tw: torso turn (+ right shoulder forward). fold: torso bend. side: torso tilt.
## px: weight forward. drop: knees. step: how far the leading foot steps in.
enum {RX, RZ, RE, LX, LZ, LE, PZ, PY, TW, FOLD, SIDE, PX, DROP, STEP, N}
## Each strike is three poses: drawn back, the moment it lands, and where it swings on to. A hero alternates between its strikes.
const STRIKES := {
	"gennaro": [
		[[-24, 140, 96, 6, 96, 76, 150, 0, -30, -16, 0, -0.10, 0.03, 0.0], [14, 70, 8, 10, 60, 30, -30, 8, 22, 26, 0, 0.17, 0.10, 0.26], [18, 44, 12, 10, 40, 30, -64, 10, 28, 36, 0, 0.15, 0.13, 0.26]],
		[[-44, 58, 64, 20, 60, 90, 8, -128, -58, 6, -6, -0.10, 0.06, 0.0], [6, 80, 10, 20, 60, 50, -6, -6, 24, 14, 4, 0.15, 0.08, 0.22], [44, 74, 30, 10, 10, 40, -8, 78, 58, 12, 8, 0.12, 0.06, 0.22]]],
	"concetta": [
		[[-46, 56, 58, 20, 60, 90, 12, -136, -66, 4, -8, -0.12, 0.05, 0.0], [6, 82, 8, 20, 60, 50, -4, -4, 28, 14, 5, 0.18, 0.07, 0.28], [48, 78, 30, 10, 10, 40, 2, 88, 66, 10, 10, 0.14, 0.05, 0.28]],
		[[52, 84, 70, 10, 60, 90, 18, 118, 54, 4, 8, -0.06, 0.05, 0.0], [10, 84, 8, 20, 40, 50, 0, 6, -10, 14, -4, 0.16, 0.07, 0.20], [-44, 62, 14, 10, -10, 40, 8, -80, -52, 8, -8, 0.12, 0.05, 0.20]],
		[[-20, 158, 92, 6, 130, 60, 158, 0, -22, -22, 0, -0.14, -0.02, 0.0], [12, 66, 6, 10, 60, 30, -34, 6, 16, 34, 0, 0.24, 0.16, 0.34], [14, 42, 10, 10, 40, 30, -58, 6, 20, 42, 0, 0.22, 0.20, 0.34]]],
	"pulcinella": [
		[[-10, -44, 18, 20, 40, 60, -118, 0, -34, 18, -8, -0.08, 0.07, 0.0], [8, 84, 14, -20, -20, 30, 24, 4, 26, 2, 4, 0.14, 0.02, 0.20], [12, 124, 34, -26, -30, 30, 76, 6, 34, -12, 6, 0.10, 0.0, 0.20]],
		[[-30, 146, 80, 10, 40, 60, 140, 0, -26, -14, 0, -0.08, 0.02, 0.0], [12, 74, 8, -10, 0, 30, -20, 6, 24, 22, 0, 0.15, 0.09, 0.22], [16, 44, 14, -16, -10, 30, -60, 8, 30, 30, 0, 0.13, 0.11, 0.22]]],
	"nunzia": [
		[[-44, 62, 98, 12, 34, 70, 62, -40, -56, 0, -6, -0.08, 0.05, 0.0], [4, 104, 6, 4, -34, 40, -8, 10, 46, 14, 4, 0.22, 0.09, 0.34], [46, 76, 30, 0, -48, 34, -26, 60, 62, 18, 8, 0.20, 0.10, 0.34]],
		[[12, 34, 70, -44, 62, 98, 20, 0, 56, 0, 6, -0.08, 0.05, 0.0], [4, -34, 40, 4, 104, 6, 10, 0, -46, 14, -4, 0.22, 0.09, 0.34], [0, -48, 34, 46, 76, 30, 0, 0, -62, 18, -8, 0.20, 0.10, 0.34]]],
	"fiammetta": [
		[[-14, 66, 118, -26, -10, 34, 46, -20, -24, -8, -4, -0.05, 0.0, 0.0], [6, 92, 6, -46, -24, 16, -42, 0, 22, 10, 2, 0.09, 0.02, 0.08], [18, 78, 8, -54, -34, 12, -62, 14, 30, 13, 4, 0.09, 0.02, 0.08]],
		[[58, 74, 84, -20, 0, 40, 24, 70, 34, -4, 6, -0.04, 0.0, 0.0], [2, 94, 6, -30, 20, 20, -30, 0, -8, 8, -2, 0.08, 0.02, 0.08], [-34, 84, 10, -40, 10, 16, -34, -50, -26, 6, -6, 0.08, 0.02, 0.08]]],
	"pasquale": [
		[[4, 14, 112, 16, 20, 40, 14, 0, -26, -8, 0, -0.07, 0.0, 0.0], [10, 92, 6, -14, -30, 50, -52, 0, 26, 12, 0, 0.12, 0.05, 0.20], [12, 78, 10, -18, -36, 50, -58, 4, 28, 14, 0, 0.11, 0.05, 0.20]],
		[[14, 96, 60, 30, 60, 128, 2, 0, 22, -10, 0, -0.05, -0.02, 0.0], [16, 44, 44, 2, 94, 2, -2, 0, -24, 10, 0, 0.09, 0.05, 0.12], [16, 42, 46, 2, 88, 4, -2, 0, -26, 10, 0, 0.09, 0.05, 0.12]]],
	"carmela": [
		[[-52, -30, 40, -58, 62, 40, 0, 0, 34, -8, 4, -0.06, 0.05, 0.0], [-46, 78, 36, -62, -44, 30, 0, 0, -30, 16, -6, 0.10, 0.05, 0.16], [-50, 92, 40, -66, -58, 30, 0, 0, -42, -6, -8, 0.12, 0.0, 0.16]],
		[[-60, 10, 60, -40, 40, 70, 0, 0, 44, -4, 10, -0.05, 0.07, 0.0], [-62, 40, 30, -58, -30, 40, 0, 0, -36, 10, 10, 0.08, 0.06, 0.12], [-58, 60, 30, -60, -50, 40, 0, 0, -50, -10, 8, 0.10, 0.01, 0.12]]],
	"rosaria": [
		[[0, -4, 60, 24, 60, 70, 42, -14, -32, -6, -4, -0.07, 0.0, 0.0], [10, 88, 12, -10, 6, 40, -46, 4, 24, 12, 2, 0.12, 0.05, 0.18], [18, 96, 20, -16, -10, 40, -72, 16, 32, 14, 4, 0.11, 0.05, 0.18]],
		[[30, 40, 90, -10, 30, 60, 26, 60, 26, -4, 4, -0.05, 0.0, 0.0], [4, 86, 14, -16, 10, 40, -40, 0, -4, 11, 0, 0.11, 0.05, 0.16], [-20, 84, 16, -20, 0, 40, -56, -44, -22, 10, -4, 0.10, 0.05, 0.16]]],
}
## Casting, by what the ability does. A weapon-bearer and a caster share these; the ultimate goes further.
const CASTS := {
	"line": [[18, 34, 122, 18, 40, 118, 24, 0, -34, 6, 0, -0.08, 0.07, 0.0], [4, 94, 4, 2, 82, 12, -46, 0, 18, 14, 0, 0.15, 0.06, 0.22], [2, 86, 8, -6, 74, 16, -50, 0, 20, 13, 0, 0.14, 0.06, 0.22]],
	"bowl": [[-6, -58, 8, 10, 60, 50, -150, 0, -48, 34, -6, -0.06, 0.15, 0.0], [6, 70, 6, -30, -20, 20, -10, 0, 30, 30, 4, 0.22, 0.14, 0.36], [6, 116, 14, -36, -34, 20, 40, 0, 38, 12, 6, 0.18, 0.06, 0.36]],
	"blast": [[-4, 150, 34, -8, 118, 40, 14, 0, -16, -18, 0, -0.08, -0.02, 0.0], [6, 84, 10, 2, 96, 6, -34, 0, 10, 18, 0, 0.12, 0.07, 0.14], [8, 70, 14, 4, 84, 10, -40, 0, 12, 20, 0, 0.11, 0.07, 0.14]],
	"nova": [[44, 64, 112, 44, 64, 112, 34, 20, 0, 28, 0, 0.0, 0.15, 0.0], [-66, 34, 8, -66, 34, 8, -14, -40, 0, -18, 0, 0.0, -0.03, 0.0], [-58, 18, 16, -58, 18, 16, -10, -36, 0, -14, 0, 0.0, 0.0, 0.0]],
	"toll": [[-66, 40, 60, -40, 30, 40, 30, -80, -44, -6, -8, 0.0, 0.03, 0.0], [44, 20, 70, -48, 24, 30, 20, 70, 30, 6, 6, 0.0, 0.05, 0.0], [20, 26, 70, -40, 20, 40, 30, 30, 14, -4, 0, 0.0, 0.03, 0.0]],
	"cone": [[-44, 58, 64, 20, 60, 90, 8, -128, -58, 6, -6, -0.10, 0.06, 0.0], [6, 80, 10, 20, 60, 50, -6, -6, 24, 14, 4, 0.15, 0.08, 0.22], [44, 74, 30, 10, 10, 40, -8, 78, 58, 12, 8, 0.12, 0.06, 0.22]],
	"ally": [[18, 40, 66, 20, 34, 124, 4, 0, 20, -4, 0, -0.03, 0.02, 0.0], [16, 44, 60, 0, 100, 8, -8, 0, -22, 8, 0, 0.08, 0.02, 0.10], [16, 42, 60, 0, 96, 14, -6, 0, -20, 7, 0, 0.08, 0.02, 0.10]],
	"buff": [[30, 60, 128, 30, 60, 128, 60, 0, 0, 16, 0, 0.0, 0.08, 0.0], [-24, 22, 84, -24, 22, 84, 66, 0, 0, -15, 0, 0.0, -0.02, 0.0], [-10, 20, 78, -10, 20, 78, 60, 0, 0, -8, 0, 0.0, 0.0, 0.0]],
	"zone": [[-24, 150, 80, -24, 130, 60, 140, 0, 0, -20, 0, -0.06, -0.02, 0.0], [10, 66, 12, 0, 40, 30, -50, 0, 0, 34, 0, 0.10, 0.18, 0.0], [10, 50, 16, -30, 20, 30, -60, 0, 0, 24, 0, 0.08, 0.14, 0.0]],
	"dash": [[10, -20, 70, 10, -20, 70, 40, 0, 0, 12, 0, 0.0, 0.10, 0.0], [10, -20, 60, 10, -20, 60, 30, 0, 0, 10, 0, 0.0, 0.06, 0.0], [10, 0, 60, 10, 0, 60, 30, 0, 0, 4, 0, 0.0, 0.02, 0.0]],
}

## A foot: planted at `at` on the ground, or on its way through the air from `from`. Positions are in the world, angles too.
class Foot:
	var end := ""                 # bones: hip or shoulder, knee, ankle
	var up := ""
	var lo := ""
	var home := Vector2.ZERO      # resting place under the body
	var side := 1.0
	var beat := 0.0               # place in the stride, 0 to 1
	var drop := 0.09              # ankle height above the sole
	var ball := 0.13
	var heel := -0.06
	var at := Vector2.ZERO
	var yaw := 0.0
	var y := 0.0
	var pitch := 0.0
	var air := false
	var free := false             # held in the air by a leap
	var kicking := false
	var gait := false
	var u := 0.0
	var span := 0.15
	var lift_at := 0.0
	var from := Vector2.ZERO
	var from_yaw := 0.0
	var from_y := 0.0
	var from_pitch := 0.0
	var since := 9.0
	var thigh := 0.0              # forward angle, for skirts
	var l1 := 0.4
	var l2 := 0.4
	var b1 := Basis()
	var b2 := Basis()

var key := ""
var like := ""                # whose strikes and carrying poses it uses
var hold := "heavy"
var st: Dictionary
var sk: Skeleton3D
var mat: ShaderMaterial
var skins: Array[MeshInstance3D] = []
var id: Dictionary = {}
var rest: Dictionary = {}
var want: Dictionary = {}     # bone -> euler degrees this frame
var now: Dictionary = {}      # bone -> smoothed rotation
var speed := 0.0              # world units a second; only needed when place() is not used
var turn := 0.0               # turning rate, radians per second
var look := 0.0               # where the hero looks, radians from straight ahead (+ left)
var stunned := false
var party := 0                 # after the last oven goes out: 1 celebrates, -1 would rather not talk about it
var party_w := 0.0
var rooted := false
var channeling := false
var dashing := false
var dash_u := 0.0             # how far through the dash
var moving := 0.0
var run := 0.0
var clock := 0.0
var phase := 0.0
var going := false
var swing_t := 9.0            # seconds since the current attack began
var swing_wind := 0.3
var swing_rest := 0.5         # seconds it takes to recover
var swing_n := 0
var cast_t := 9.0
var cast_len := 0.3
var cast_slot := 0
var cast_kind := "line"
var flinch := 0.0
var dead_t := -1.0
var springs: Dictionary = {}
var feet: Array[Foot] = []
var leg := 0.8                # leg length
var spin := 0.0
var off_grip := 0.0
var glow_light: OmniLight3D
var ride: MeshInstance3D      # what a rider dashes on
var ball_roll := 0.0
var ball_away := 0.0          # seconds until the ball is back at her feet
# Where the body is on the ground
var spot := Vector2.ZERO
var yaw := 0.0
var vel := Vector2.ZERO
var size := 1.0
var placed := false
var heading := Vector2.RIGHT
var aim_vel := Vector2.ZERO   # velocity as the feet anticipate it
var last_spot := Vector2.INF
var last_vel := Vector2.ZERO
var wait_dip := 0.0           # how far the hips drop so that the legs reach
var landed := 0.0             # knees giving after a leap
var atk := PackedFloat32Array()
var atk_w := 0.0
var cst := PackedFloat32Array()
var cst_w := 0.0

static func make(key_: String, fine := false) -> Rig:
	var r := Rig.new()
	r.key = key_
	r.like = LIKE.get(key_, key_)
	r.st = STYLE[key_]
	r.hold = r.st.hold
	r.sk = Sculpts.spawn(key_, fine)
	r.add_child(r.sk)
	for m in r.sk.find_children("*", "MeshInstance3D", true, false):
		r.skins.append(m)
	r.mat = r.skins[0].material_override
	for i in r.sk.get_bone_count():
		var n := r.sk.get_bone_name(i)
		r.id[n] = i
		r.rest[n] = r.sk.get_bone_global_rest(i).origin
		r.now[n] = Quaternion.IDENTITY
	r.clock = randf() * 9.0
	r.atk.resize(N)
	r.cst.resize(N)
	r._make_feet()
	if key_ in ["rosaria", "gennaro", "pasquale"]:
		r.glow_light = OmniLight3D.new()
		r.glow_light.light_color = {"rosaria": Color(1, 0.62, 0.28), "gennaro": Color(1, 0.45, 0.15), "pasquale": Color(0.5, 0.58, 1)}[key_]
		r.glow_light.light_energy = 1.3
		r.glow_light.omni_range = 4.0
		r.add_child(r.glow_light)
	if key_ == "nunzia" and Creatures.exists("scooter"):
		r.ride = Creatures.spawn("scooter")
		r.ride.visible = false
		r.add_child(r.ride)
	return r

func _make_feet() -> void:
	var sets := [["leg_r", "shin_r", "foot_r", 1.0, 0.0], ["leg_l", "shin_l", "foot_l", -1.0, 0.5]]
	if hold == "beast":
		sets = [["arm_r", "fore_r", "hand_r", 1.0, 0.0], ["arm_l", "fore_l", "hand_l", -1.0, 0.5], ["leg_r", "shin_r", "foot_r", 1.0, 0.55], ["leg_l", "shin_l", "foot_l", -1.0, 0.05]]
	for s: Array in sets:
		var f := Foot.new()
		f.up = s[0]
		f.lo = s[1]
		f.end = s[2]
		f.side = s[3]
		f.beat = s[4]
		var a: Vector3 = rest[f.up]
		var b: Vector3 = rest[f.lo]
		var c: Vector3 = rest[f.end]
		f.drop = c.y
		f.l1 = a.distance_to(b)
		f.l2 = b.distance_to(c)
		f.b1 = _frame(-(b - a).normalized(), Vector3(0, 0, 1))
		f.b2 = _frame(-(c - b).normalized(), Vector3(0, 0, 1))
		if hold == "beast":
			f.home = Vector2(c.x + 0.03, c.z)
			f.ball = 0.03
			f.heel = -0.03
			leg = 1.0
		else:
			f.home = Vector2(c.x + (float(st.front) if f.side < 0.0 else float(st.back)) + 0.02, c.z * float(st.wide))
			leg = a.y - c.y
		feet.append(f)
	_stand()

static func _frame(y: Vector3, z: Vector3) -> Basis:
	z = (z - y * z.dot(y)).normalized()
	return Basis(y.cross(z), y, z)

# ---------------------------------------------------------------- what the match tells it

## Where the body stands on the ground, which way it faces, and how fast it is really travelling. World units.
func place(p: Vector2, yaw_: float, v: Vector2, size_: float) -> void:
	placed = true
	spot = p
	yaw = yaw_
	vel = v
	size = size_
	speed = v.length()

func attack(windup: float, period := 1.2) -> void:
	swing_t = 0.0
	swing_wind = maxf(0.06, windup)
	swing_rest = clampf(period - windup - 0.05, 0.18, 0.55)
	swing_n += 1

## The swing was called off before it landed: let the weapon drop instead of finishing a hit that never happens.
func call_off() -> void:
	if swing_t < swing_wind:
		swing_t = swing_wind + swing_rest * 0.45

func cast(slot: int, length: float, kind := "line") -> void:
	cast_t = 0.0
	cast_len = maxf(0.10, length)
	cast_slot = slot
	cast_kind = kind
	if key == "concetta" and kind == "line":
		cast_kind = "bowl"
	if key == "pulcinella" and kind == "nova":
		cast_kind = "toll"
	if not CASTS.has(cast_kind):
		cast_kind = "line"
	swing_t = 9.0

func interrupt() -> void:
	cast_t = 9.0

## A blow lands. `push` is the direction it comes from in body space (x forward, y right), scaled by how hard it hits.
func hurt(push := Vector2(-1, 0), power := 1.0) -> void:
	flinch = maxf(flinch, clampf(power, 0.35, 1.0))
	_kick("hit_z", push.x * -470.0 * power)
	_kick("hit_x", push.y * 360.0 * power)
	_kick("hit_y", (push.y + 0.3 * push.x) * 380.0 * power)
	_kick("com_x", push.x * 1.5 * power)
	_kick("com_z", push.y * 1.5 * power)

func _kick(n: String, v: float) -> void:
	var s: Vector2 = springs.get(n, Vector2.ZERO)
	springs[n] = Vector2(s.x, s.y + v)

func _add(b: String, x: float, y: float, z: float) -> void:
	want[b] = want.get(b, Vector3.ZERO) + Vector3(x, y, z)

static func _ease(a: float, b: float, x: float) -> float:
	x = clampf((x - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## Spring follower: overshoots and settles, which is what makes cloth, hair and body weight feel heavy.
func _spring(n: String, goal: float, dt: float, stiff := 90.0, damp := 9.0) -> float:
	var s: Vector2 = springs.get(n, Vector2(goal, 0))
	var steps := maxi(1, ceili(dt / 0.012))
	for i in steps:
		var h := dt / steps
		s.y += ((goal - s.x) * stiff - s.y * damp) * h
		s.x += s.y * h
	springs[n] = s
	return s.x

# ---------------------------------------------------------------- one frame

func animate(dt: float) -> void:
	dt = minf(dt, 0.05)
	clock += dt
	swing_t += dt
	cast_t += dt
	flinch = maxf(0.0, flinch - dt * 5.0)
	landed = maxf(0.0, landed - dt * 3.2)
	party_w = lerpf(party_w, 1.0 if party != 0 and dead_t < 0.0 else 0.0, 1.0 - exp(-dt * 5.0))
	if not placed:                       # shown on its own: run on the spot over imaginary ground
		vel = Vector2(speed, 0)
		spot += vel * dt
	if dead_t >= 0.0:
		dead_t += dt
		vel = Vector2.ZERO
	var v := vel.length()
	moving = lerpf(moving, 1.0 if v > 0.35 else 0.0, 1.0 - exp(-dt * 14.0))
	run = lerpf(run, clampf((v / size - 0.9) / 1.3, 0.0, 1.0), 1.0 - exp(-dt * 14.0))
	want.clear()
	_curves()
	_weight(dt)
	if hold == "beast":
		_beast(dt)
	else:
		_person(dt)
	for b: String in want:
		if b.begins_with("leg") or b.begins_with("shin") or b.begins_with("foot"):
			continue
		var e: Vector3 = want[b]
		var q := Basis.from_euler(e * (PI / 180.0)).get_rotation_quaternion()
		var rate := 24.0
		if (atk_w > 0.02 or cst_w > 0.02) and dead_t < 0.0:
			rate = 70.0
		now[b] = (now[b] as Quaternion).slerp(q, 1.0 - exp(-dt * rate))
		sk.set_bone_pose_rotation(id[b], now[b])
	_feet(dt)
	_skirts(dt)
	_prop(dt)
	if hold == "kick":
		_ball(dt)
	if ride:
		ride.visible = dashing and dead_t < 0.0
		ride.position = Vector3(0.05, 0.0, 0.0)
		ride.rotation = Vector3(deg_to_rad(clampf(-turn * 3.0, -20.0, 20.0)), 0, 0.10 * sin(dash_u * PI))
	if glow_light:
		var at := sk.get_bone_global_pose(id["prop" if key in ["rosaria", "pasquale"] else "chest"]).origin
		glow_light.position = at + Vector3(0.35, 0.3, 0)
		glow_light.light_energy = (1.15 + 0.2 * sin(clock * 9.0) * sin(clock * 5.3) + 1.6 * cst_w) * (1.0 - _ease(0.3, 1.2, dead_t))
	if key == "mimi":
		_play(dt)
	else:
		_second_hand(dt)
	mat.set_shader_parameter("flash", Color(1.0, 0.28, 0.2, flinch * 0.42))
	last_vel = vel

## Inertia: the hips trail a sudden start, run on past a sudden stop, and swing wide in a turn.
func _weight(dt: float) -> void:
	var dv := (vel - last_vel) / size
	if dashing or dead_t >= 0.0:
		dv = Vector2.ZERO
	dv = dv.limit_length(4.0)
	var c := cos(yaw)
	var s := sin(yaw)
	var fwd := dv.x * c - dv.y * s
	var right := dv.x * s + dv.y * c
	_kick("com_x", -fwd * (0.16 if fwd > 0.0 else 0.62))
	_kick("com_z", -right * 0.45)
	_kick("lean", fwd * (34.0 if fwd > 0.0 else 52.0))
	_kick("bank", right * 26.0)
	_spring("com_x", 0.0, dt, 95.0, 11.0)
	_spring("com_z", 0.0, dt, 95.0, 11.0)

## Works out which poses the attack and the cast are in, and how strongly they show. The blow lands exactly at the wind-up's end.
func _curves() -> void:
	atk_w = 0.0
	cst_w = 0.0
	if dead_t >= 0.0 or stunned:
		return
	var quick := 1.0 + 0.7 * moving                      # drop the follow-through sooner when walking off
	if swing_t < swing_wind + swing_rest and STRIKES.has(like):
		var set_: Array = STRIKES[like]
		atk_w = _ease(0.0, swing_wind * 0.45, swing_t) * (1.0 - _ease(swing_wind + swing_rest * 0.30 / quick, swing_wind + swing_rest / quick, swing_t))
		_through(set_[swing_n % set_.size()], swing_t, swing_wind, atk)
	if cast_t < cast_len + 0.5 and hold != "aim" and hold != "beast":
		cst_w = _ease(0.0, cast_len * 0.4, cast_t) * (1.0 - _ease(cast_len + 0.14 / quick, cast_len + 0.48 / quick, cast_t))
		_through(CASTS[cast_kind], cast_t, cast_len, cst)
		if cast_slot == 3:
			for i: int in [TW, FOLD, SIDE, PX, DROP, STEP]:
				cst[i] *= 1.3

func _through(p: Array, t: float, w: float, out: PackedFloat32Array) -> void:
	var a: Array = p[0]
	var b: Array = p[1]
	var c: Array = p[2]
	if t < w:
		var k := clampf((t / w - 0.60) / 0.40, 0.0, 1.0)
		k = k * k * (1.6 - 0.6 * k)                       # gathers speed right up to the blow
		var settle := 0.86 + 0.14 * _ease(0.0, 0.6, t / w)
		for i in N:
			out[i] = lerpf(float(a[i]) * settle, b[i], k)
	else:
		var k := 1.0 - pow(1.0 - clampf((t - w) / 0.16, 0.0, 1.0), 2.4)
		for i in N:
			out[i] = lerpf(b[i], c[i], k)
	out[STEP] = b[STEP]                                    # the step starts with the wind-up, so the foot is down when the blow lands

func _ch(i: int) -> float:
	return atk[i] * atk_w * (1.0 - cst_w) + cst[i] * cst_w

# ---------------------------------------------------------------- feet

func _to_local(p: Vector2) -> Vector2:
	var d := (p - spot) / size
	var c := cos(yaw)
	var s := sin(yaw)
	return Vector2(d.x * c - d.y * s, d.x * s + d.y * c)

func _to_world(p: Vector2) -> Vector2:
	var c := cos(yaw)
	var s := sin(yaw)
	return spot + Vector2(p.x * c + p.y * s, -p.x * s + p.y * c) * size

func _stand() -> void:
	for f in feet:
		f.at = _to_world(f.home)
		f.yaw = yaw - deg_to_rad(float(st.toe)) * f.side
		f.y = 0.0
		f.pitch = 0.0
		f.air = false
		f.free = false
	last_spot = spot

func _lift(f: Foot, gait: bool, span := 0.15) -> void:
	f.air = true
	f.free = false
	f.gait = gait
	f.u = 0.0
	f.span = span
	f.from = f.at
	f.from_yaw = f.yaw
	f.from_y = f.y
	f.from_pitch = f.pitch

func _feet(dt: float) -> void:
	if last_spot == Vector2.INF or spot.distance_to(last_spot) > (1.4 if not dashing else 3.0):
		aim_vel = vel
		_stand()
	last_spot = spot
	aim_vel = aim_vel.lerp(vel, 1.0 - exp(-dt * 30.0))
	var v := vel.length()
	var swerve := v > 0.35 and heading.dot(vel / v) < 0.80      # a sudden change of direction: feet in the air find a new place to land
	if v > 0.35:
		if swerve:
			aim_vel = vel
		heading = vel / v
	var vr := v / size
	var dir := aim_vel.normalized() if aim_vel.length() > 0.2 else Vector2(cos(yaw), -sin(yaw))
	var gallop := dashing and String(st.dash) in ["charge", "gallop"]
	var stride: float = leg * lerpf(1.5, float(st.stride), run) * (1.0 + clampf((vr - 2.8) * 0.12, 0.0, 0.9))
	var duty: float = lerpf(0.60, float(st.duty), run) - (0.12 if gallop else 0.0)
	var cad := vr / stride                                 # cycles a second
	var was := going
	var leaping := dashing and not gallop
	going = v > 0.35 and not leaping and dead_t < 0.0
	if going and not was:
		var hind := feet[0]                                   # the trailing foot steps first, and quickly
		for f in feet:
			if (f.at - spot).dot(dir) < (hind.at - spot).dot(dir) - 0.02:
				hind = f
		phase = fposmod(0.76 - hind.beat, 1.0)
	if going:
		phase = fposmod(phase + cad * dt, 1.0)
	var toe := deg_to_rad(float(st.toe)) * lerpf(1.0, 0.35, run)
	var narrow := lerpf(1.0, 0.62 if hold != "beast" else 0.9, run)
	var step_in := _ch(STEP)
	var lead := -1.0 if like != "nunzia" or swing_n % 2 == 0 else 1.0
	var flying := 0
	for f in feet:
		if f.air:
			flying += 1
	for f in feet:
		var ph := fposmod(phase + f.beat, 1.0)
		var home := f.home
		if step_in > 0.03 and moving < 0.5 and f.side == lead and hold != "beast":
			home.x += step_in
		f.since += dt
		var kick_at := _kick_foot() if hold == "kick" and f.side > 0.0 and not leaping else Vector3.ZERO
		if kick_at != Vector3.ZERO:                          # the striking leg: drawn back, through the ball, and up
			var h := _to_local(f.at)
			var k := 1.0 - exp(-dt * 60.0)
			f.at = _to_world(h.lerp(Vector2(kick_at.x, f.home.y * (1.0 - 0.8 * clampf(kick_at.x, 0.0, 1.0))), k))
			f.y = lerpf(f.y, kick_at.y, k)
			f.pitch = lerpf(f.pitch, kick_at.z, k)
			f.yaw = lerp_angle(f.yaw, yaw, k)
			f.air = true
			f.gait = false
			f.kicking = true
			continue
		if f.kicking:
			f.kicking = false
			_lift(f, false, 0.15)
		if leaping or (dead_t >= 0.0 and f.free):
			var t := _leap_foot(f)
			var here := _to_local(f.at)
			var k := 1.0 - exp(-dt * 22.0)
			f.at = _to_world(here.lerp(Vector2(t.x, t.z), k))
			f.y = lerpf(f.y, t.y, k)
			f.pitch = lerpf(f.pitch, -38.0, k)
			f.yaw = lerp_angle(f.yaw, yaw, k)
			f.air = true
			f.free = true
			continue
		if f.free:                                          # touching down after a leap
			_lift(f, false, 0.09 if f.side < 0.0 else 0.14)
			landed = 1.0
		if f.air:
			if swerve and going:
				_lift(f, ph >= duty and ph < 0.72, 0.12)
				f.lift_at = ph
			if f.gait and not going:                          # stopping: bring the foot down where it will stand
				_lift(f, false, 0.12)
			elif not f.gait and going and ph >= duty and ph < 0.78 and f.u < 0.5:
				_lift(f, true)
				f.lift_at = ph
			var goal := Vector2.ZERO
			var goal_yaw := yaw - toe * f.side
			var side_off := Vector2(sin(yaw), cos(yaw)) * f.home.y * narrow * size
			var foot_x := Vector2.ZERO
			if hold == "beast":
				foot_x = Vector2(cos(yaw), -sin(yaw)) * f.home.x * size
			if f.gait:
				f.u = (ph - f.lift_at) / maxf(0.02, 1.0 - f.lift_at)
				if ph < f.lift_at - 0.02:
					f.u = 1.0
				var left := 0.0 if f.u >= 1.0 else (1.0 - ph) / maxf(0.05, cad)
				goal = spot + aim_vel * left + side_off + foot_x + dir * stride * duty * 0.40 * size
			else:
				f.u += dt / f.span
				var left := maxf(0.0, 1.0 - f.u) * f.span
				if going:
					var p := fposmod(ph + cad * left, 1.0)
					p = p if p < duty else 0.0
					goal = spot + aim_vel * left + side_off + foot_x + dir * stride * (duty * 0.40 - p) * size
				else:
					goal = _to_world(home) + vel * left
			var u := clampf(f.u, 0.0, 1.0)
			var e := u * u * (3.0 - 2.0 * u)
			f.at = f.from.lerp(goal, e)
			f.yaw = lerp_angle(f.from_yaw, goal_yaw, e)
			var high: float = float(st.lift) * run * (1.25 if gallop else 1.0) if f.gait or going else 0.07
			f.y = f.from_y * (1.0 - e) + sin(pow(u, 0.74) * PI) * maxf(high, 0.06)
			var kick := lerpf(-10.0, -66.0, run) if f.gait else -12.0
			f.pitch = lerpf(lerpf(f.from_pitch, kick, _ease(0.0, 0.30, u)), 12.0 * run if f.gait else 0.0, _ease(0.40, 0.98, u))
			if f.u >= 1.0:
				f.air = false
				f.y = 0.0
				f.since = 0.0
		else:
			var here := _to_local(f.at)
			var back := -(f.at - spot).dot(dir) / size + (f.home.x if hold == "beast" else 0.0)
			f.pitch = lerpf(f.pitch, 0.0, 1.0 - exp(-dt * 34.0))
			if going:
				f.pitch = minf(f.pitch, -52.0 * _ease(leg * 0.14, leg * 0.66, back) * run) if back > leg * 0.14 else f.pitch
				if ph >= duty and ph < 0.80:
					_lift(f, true)
					f.lift_at = ph
				elif back > leg * 0.80 or (f.at - spot).length() / size > leg * 1.15 + absf(f.home.x if hold == "beast" else 0.0):
					_lift(f, false, 0.10)
				var off := wrapf(f.yaw - yaw, -PI, PI)
				if absf(off) > 0.95:                             # pivots on the ball when the body has turned too far
					f.yaw = yaw + clampf(off, -0.95, 0.95)
			elif dead_t < 0.0:
				var far := here.distance_to(home)
				var off := absf(wrapf(f.yaw - (yaw - toe * f.side), -PI, PI))
				var hurry := step_in > 0.03 or atk_w > 0.1 or cst_w > 0.1
				if (far > (0.10 if not hurry else 0.06) or off > 0.42) and (flying == 0 or (hurry and hold != "beast")):
					_lift(f, false, 0.11 if hurry or far > 0.3 else 0.17)
					flying += 1
	_legs(dt)

## Where a foot is held during a leap, in body space.
func _leap_foot(f: Foot) -> Vector3:
	var tuck := sin(dash_u * PI)
	match String(st.dash):
		"pounce": return Vector3(0.36 if f.side < 0.0 else -0.56, 0.12 + (0.86 if f.side < 0.0 else 0.66) * tuck, f.home.y)
		"ride": return Vector3(0.24, 0.20, f.home.y * 0.8)
		"hop": return Vector3(0.26 if f.side < 0.0 else 0.04, 0.06 + (0.62 if f.side < 0.0 else 0.50) * tuck, f.home.y * 1.1)
	return Vector3(-0.10 if f.side < 0.0 else -0.24, 0.03, f.home.y * 0.8)

## The shot in progress: seconds since it began and seconds until the ball is struck. Both zero when there is none.
func _shot() -> Vector2:
	if dead_t >= 0.0 or stunned:
		return Vector2.ZERO
	if cast_t < cast_len + 0.26 and cast_kind in ["line", "blast", "cone", "bowl", "nova", "zone"]:
		return Vector2(cast_t, cast_len)
	return Vector2(swing_t, swing_wind) if swing_t < swing_wind + 0.26 else Vector2.ZERO

## Striking foot in body space: x forward, y height, z pitch.
func _kick_foot() -> Vector3:
	var s := _shot()
	if s == Vector2.ZERO:
		return Vector3.ZERO
	var draw := _ease(0.0, s.y * 0.62, s.x)
	var hit := pow(clampf((s.x / s.y - 0.62) / 0.38, 0.0, 1.0), 1.6)
	var on := _ease(s.y, s.y + 0.13, s.x)
	var out := _ease(s.y + 0.15, s.y + 0.26, s.x)
	var x := lerpf(lerpf(-0.12, -0.52, draw), 0.36, hit) + 0.26 * on - 0.40 * out
	var y := lerpf(lerpf(0.02, 0.34, draw), 0.05, hit) + 0.58 * on - 0.46 * out
	return Vector3(x, y, lerpf(lerpf(0.0, -70.0, draw), -34.0, hit) + 60.0 * on)

## Carmela's ball: rolls ahead of her at a run, goes when she strikes it, and is flicked back up a moment later.
func _ball(dt: float) -> void:
	var s := _shot()
	if s != Vector2.ZERO and s.x >= s.y:
		ball_away = 0.42
	elif dead_t < 0.0:
		ball_away = maxf(0.0, ball_away - dt)
	var back := 1.0 - _ease(0.0, 0.20, ball_away)
	var ahead := (0.16 + 0.20 * absf(sin(phase * PI))) * run * moving
	var hold_up := _hop() * 1.2
	if channeling:                                            # keepy-uppy while she waits
		hold_up = absf(sin(clock * 5.0)) * 0.75
	var drop := _ease(0.0, 1.0, dead_t) if dead_t >= 0.0 else 0.0
	sk.set_bone_pose_position(id.float, rest.float + Vector3(ahead + drop * 0.7, hold_up + (1.0 - back) * 0.9, drop * 0.3))
	sk.set_bone_pose_scale(id.float, Vector3.ONE * maxf(0.001, back))
	ball_roll = fposmod(ball_roll - speed / size * dt / 0.15, TAU)
	sk.set_bone_pose_rotation(id.float, Quaternion(Vector3(0, 0, 1), ball_roll))

func _hop() -> float:
	if not dashing:
		return 0.0
	return {"pounce": 0.62, "hop": 0.38}.get(st.dash, 0.0) * 4.0 * dash_u * (1.0 - dash_u)

## Drops the hips until the standing legs reach, then solves each leg to its foot.
func _legs(dt: float) -> void:
	var hips_q: Quaternion = now.hips
	var hips_at := sk.get_bone_pose_position(id.hips)
	var goals: Array[Vector3] = []
	var dip := 0.0
	for f in feet:
		var g := _ankle(f)
		goals.append(g)
		if f.air:
			continue
		var root := _root(f, hips_at, hips_q)
		var flat := Vector2(root.x - g.x, root.z - g.z).length()
		var reach := (f.l1 + f.l2) * 0.992
		var need := root.y - g.y - sqrt(maxf(0.04, reach * reach - flat * flat))
		if need > 0.26 and dead_t < 0.0 and f.since > 0.05:       # too far to stand on: take a quick step instead of squatting
			_lift(f, false, 0.11)
			continue
		dip = maxf(dip, need)
	dip = clampf(dip, 0.0, 0.24) if dead_t < 0.0 else 0.0
	wait_dip = lerpf(wait_dip, dip, 1.0 - exp(-dt * (40.0 if dip > wait_dip else 13.0)))
	if wait_dip > 0.0005:
		hips_at.y -= wait_dip
		sk.set_bone_pose_position(id.hips, hips_at)
	for i in feet.size():
		var f := feet[i]
		var off := wrapf(f.yaw - yaw, -PI, PI)
		var knee := off * 0.5
		var parent := hips_q
		if f.up.begins_with("arm"):
			parent = sk.get_bone_global_pose(id.chest).basis.get_rotation_quaternion()
		var foot_q := Quaternion(Vector3.UP, off) * Quaternion(Vector3(0, 0, 1), deg_to_rad(f.pitch))
		f.thigh = _limb(f, _root(f, hips_at, hips_q), goals[i], Vector3(cos(knee), 0.12, -sin(knee)), parent, foot_q)

func _root(f: Foot, hips_at: Vector3, hips_q: Quaternion) -> Vector3:
	if f.up.begins_with("arm"):
		return sk.get_bone_global_pose(id[f.up]).origin
	return hips_at + hips_q * ((rest[f.up] as Vector3) - (rest.hips as Vector3))

## Ankle position for a foot that rolls over its heel when it lands and over its ball when it leaves.
func _ankle(f: Foot) -> Vector3:
	var p := _to_local(f.at)
	var a := deg_to_rad(f.pitch)
	var piv := f.ball if a < 0.0 else f.heel
	var x := piv + (-piv * cos(a) - f.drop * sin(a))
	var y := -piv * sin(a) + f.drop * cos(a)
	var off := f.yaw - yaw
	return Vector3(p.x + x * cos(off), f.y + y, p.y - x * sin(off))

func _limb(f: Foot, root: Vector3, goal: Vector3, pole: Vector3, parent: Quaternion, end_q: Quaternion) -> float:
	var d := goal - root
	var dist := clampf(d.length(), absf(f.l1 - f.l2) + 0.05, (f.l1 + f.l2) * 0.998)
	var dir := d.normalized()
	pole = (pole - dir * pole.dot(dir)).normalized()
	var a := acos(clampf((f.l1 * f.l1 + dist * dist - f.l2 * f.l2) / (2.0 * f.l1 * dist), -1.0, 1.0))
	var knee := root + (dir * cos(a) + pole * sin(a)) * f.l1
	var hinge := dir.cross(pole)
	var q1 := (_frame((root - knee).normalized(), hinge) * f.b1.transposed()).get_rotation_quaternion()
	var q2 := (_frame((knee - root - dir * dist).normalized(), hinge) * f.b2.transposed()).get_rotation_quaternion()
	sk.set_bone_pose_rotation(id[f.up], parent.inverse() * q1)
	sk.set_bone_pose_rotation(id[f.lo], q1.inverse() * q2)
	sk.set_bone_pose_rotation(id[f.end], q2.inverse() * end_q)
	var t := knee - root
	return rad_to_deg(atan2(t.x, -t.y))

## Skirts and coat tails are pushed by the thighs, so legs never cut through the cloth.
func _skirts(dt: float) -> void:
	if hold == "beast" or not id.has("skirt_f"):
		return
	var hips := rad_to_deg((now.hips as Quaternion).get_euler().z)
	var most := maxf(0.0, maxf(feet[0].thigh, feet[1].thigh) - hips - 10.0)
	var least := minf(0.0, minf(feet[0].thigh, feet[1].thigh) - hips + 6.0)
	var blow := maxf(-46.0, _spring("s2", -minf(speed, 9.0) * 5.0, dt, 60.0, 6.0)) + sin(clock * 9.0) * 2.5 * moving
	var push: float = {"fiammetta": 0.16, "rosaria": 0.52, "assunta": 0.22, "munaciello": 0.42, "sasa": 0.70}.get(key, 0.80)                  # long robes hang from the knee, not the thigh
	var f := maxf(most * push, _spring("s1", -speed * 1.5, dt, 70.0, 7.0))
	var b := minf(least * push + 4.0, blow)
	if dead_t >= 0.0:
		f = clampf(f, -10.0, 40.0)
		b = clampf(b, -20.0, 10.0)
	var sway := clampf(springs.get("bank", Vector2.ZERO).x, -14.0, 14.0)
	for s: Array in [["skirt_f", f], ["skirt_b", b]]:
		var q := Basis.from_euler(Vector3(-sway * 0.6, 0, s[1]) * (PI / 180.0)).get_rotation_quaternion()
		now[s[0]] = (now[s[0]] as Quaternion).slerp(q, 1.0 - exp(-dt * 38.0))
		sk.set_bone_pose_rotation(id[s[0]], now[s[0]])

# ---------------------------------------------------------------- people

func _person(dt: float) -> void:
	var p := phase * TAU
	var duty: float = st.duty
	var mid := (phase - duty * 0.5) * TAU                   # zero when the weight is right over the right foot
	var breathe := sin(clock * 1.7)
	var still := 1.0 - moving
	var lean: float = _spring("lean", float(st.lean) * run * moving, dt, 110.0, 12.0)
	var bank: float = _spring("bank", clampf(-turn * 2.6, -15.0, 15.0) * moving, dt, 80.0, 10.0)
	# Hips: lowest over the planted foot at a run, swinging from foot to foot
	var shift := sin(clock * 0.62 + sin(clock * 0.21) * 1.5) * still       # idle: weight moves from leg to leg
	var bob: float = -float(st.bounce) * cos(mid * 2.0) * run * moving - (0.035 * run + 0.012) * moving - still * (0.012 + 0.005 * breathe + 0.012 * absf(shift))
	var hip_yaw: float = float(st.twist) * cos(p) * moving
	var hip_roll: float = (-3.5 - 60.0 * float(st.sway)) * cos(mid) * moving - shift * 2.4
	var side: float = float(st.sway) * cos(mid) * moving + shift * 0.030
	var crouch: float = float(st.crouch) + _ch(DROP) + (0.02 if channeling else 0.0) + 0.13 * landed * landed
	var hop := _hop()
	var com := Vector2(clampf(springs.com_x.x, -0.10, 0.10), clampf(springs.com_z.x, -0.10, 0.10))
	var hips_at: Vector3 = rest.hips + Vector3(com.x + _ch(PX) * still, bob - _spring("drop", crouch, dt, 420.0, 38.0) + hop, side + com.y)
	if key == "fiammetta":
		hips_at.y += (0.05 + sin(clock * 1.9) * 0.03) * (1.0 if dead_t < 0.0 else 0.0)
	var pitch := lean
	var dash_style: String = st.dash if dashing else ""
	match dash_style:
		"charge": pitch += 24.0
		"pounce": pitch += lerpf(10.0, 34.0, dash_u)
		"ride": pitch = 14.0
		"glide": pitch += 20.0
		"hop": pitch -= 16.0 * sin(dash_u * PI)
	if dash_style != "":
		hips_at.y -= {"charge": 0.08, "ride": 0.12}.get(dash_style, 0.0)
	_add("hips", hip_roll + bank * 0.5, hip_yaw, -pitch * 0.42)
	# The spine counters the hips, so the shoulders swing against the legs
	var chest_yaw := -hip_yaw * 1.9
	var look_c := clampf(rad_to_deg(look), -80.0, 80.0)
	_add("spine", -hip_roll * 0.7, chest_yaw * 0.4 + look_c * 0.10, -pitch * 0.34 + breathe * 0.7 * still)
	_add("chest", -hip_roll * 0.5 + bank * 0.25, chest_yaw * 0.6 + look_c * 0.18, -pitch * 0.24 - breathe * 1.2)
	var idle_look := sin(clock * 0.43) * sin(clock * 0.29) * 26.0 * still * (1.0 - clampf(absf(look_c) / 8.0, 0.0, 1.0))
	_add("neck", 0, idle_look * 0.4 + look_c * 0.22, pitch * 0.40)
	_add("head", -bank * 0.6, idle_look * 0.6 - chest_yaw * 0.55 + look_c * 0.36, pitch * 0.42 + breathe * 0.6 + cos(mid * 2.0 - 0.6) * 2.0 * run * moving)
	_arms(dt, p, breathe)
	# Attack and cast drive the whole body from the hips up
	var tw := _ch(TW)
	var fold := _ch(FOLD)
	var tilt := _ch(SIDE)
	_add("hips", tilt * 0.3, tw * 0.34, -fold * 0.18)
	_add("spine", tilt * 0.4, tw * 0.34, -fold * 0.40)
	_add("chest", tilt * 0.5, tw * 0.40, -fold * 0.46)
	_add("neck", 0, -tw * 0.42, fold * 0.36)
	_add("head", -tilt * 0.6, -tw * 0.40, fold * 0.42)
	# Being hit
	var hz := clampf(_spring("hit_z", 0.0, dt, 170.0, 15.0), -26.0, 26.0)
	var hx := clampf(_spring("hit_x", 0.0, dt, 170.0, 15.0), -18.0, 18.0)
	var hy := clampf(_spring("hit_y", 0.0, dt, 170.0, 15.0), -20.0, 20.0)
	_add("spine", hx * 0.5, hy * 0.5, hz * 0.5)
	_add("chest", hx * 0.6, hy * 0.7, hz * 0.7)
	_add("head", hx * -0.5, hy * 0.5, hz * -0.7)
	if stunned and dead_t < 0.0:
		_add("spine", sin(clock * 2.6) * 5.0, 0, -8.0)
		_add("chest", sin(clock * 2.6 - 0.5) * 7.0, 0, -15.0)
		_add("head", sin(clock * 2.6 - 1.1) * 14.0, cos(clock * 2.6) * 12.0, -20.0)
	if key == "concetta" and cast_kind == "nova" and cst_w > 0.0 or (like == "nunzia" and cast_kind == "nova" and cst_w > 0.0):
		spin = 360.0 * _ease(cast_len * 0.45, cast_len + 0.22, cast_t)
	else:
		spin = 0.0
	if dead_t >= 0.0:
		hips_at = _die(hips_at)
	sk.set_bone_pose_position(id.hips, hips_at)
	sk.rotation.y = deg_to_rad(spin)
	_cloth(dt, bank, lean, tw, dash_style)

## Cloth and hair trail behind the motion, then swing through.
func _cloth(dt: float, bank: float, lean: float, tw: float, dash_style: String) -> void:
	var fall: float = -springs.get("drop", Vector2.ZERO).y * 5.0                         # dropping lifts the cape
	var drag := -minf(speed, 9.0) * (8.5 if hold != "heavy" else 6.0)
	if dash_style == "hop":
		drag = 26.0
	var flut := sin(clock * 9.0) * 3.0 * moving + sin(clock * 1.3) * 1.6
	var kick := tw * 0.25
	var fan := clampf(bank * 0.9, -22.0, 22.0)
	var flat := 0.0 if dead_t < 0.0 else _ease(0.1, 0.8, dead_t)
	_add("cape1", fan * 0.5, 0, clampf(_spring("c1", drag * 0.55 + lean * 0.8, dt, 80.0, 8.0) + flut * 0.4 - fall * 0.2, -56.0, 6.0) * (1.0 - flat))
	_add("cape2", kick + fan * 0.7, 0, clampf(_spring("c2", drag * 0.35, dt, 55.0, 6.0) + flut - fall * 0.4, -44.0, 14.0) * (1.0 - flat))
	_add("cape3", kick + fan * 0.9, 0, clampf(_spring("c3", drag * 0.30, dt, 40.0, 5.0) + sin(clock * 9.0 - 1.2) * 5.0 * moving - fall * 0.5, -44.0, 18.0) * (1.0 - flat))
	_add("hair", bank * 0.8, _spring("h2", -tw * 0.3, dt, 70.0, 6.0), clampf(_spring("h1", -speed * 6.5, dt, 60.0, 5.5) + flut * 0.7 + sin(phase * TAU * 2.0) * 6.0 * run * moving, -44.0, 16.0))
	if key in ["fiammetta", "pasquale", "assunta"]:
		var fall_u := _ease(0.0, 0.8, dead_t)
		_add("float", 0, fposmod(clock * 34.0 + _spring("orb", cst_w * 150.0, dt, 30.0, 6.0), 360.0), sin(clock) * 4.0 + clampf(-speed * 2.5, -14.0, 0.0))
		now["float"] = Basis.from_euler((want["float"] as Vector3) * (PI / 180.0)).get_rotation_quaternion()
		sk.set_bone_pose_position(id.float, rest.float + Vector3(_spring("orbx", -vel.length() * 0.035, dt, 40.0, 6.0), sin(clock * 1.4) * 0.05 - fall_u * 0.9 + 0.15 * cst_w, 0))

## Falling: the knees go first, then the body tips, and the feet stay on the ground for as long as they can.
func _die(at: Vector3) -> Vector3:
	var t := dead_t
	var knees := _ease(0.0, 0.26, t)
	var tip := _ease(0.16, 0.66, t)
	var rock := sin(clampf((t - 0.66) / 0.22, 0.0, 1.0) * PI) * 3.0           # settles after hitting the ground
	var how: String = st.fall
	var low: float = {"kneel": 0.40, "sit": 0.30, "sink": 0.36}.get(how, 0.19)
	match how:
		"back", "plank":
			var stiff := 1.0 if how == "plank" else 0.0
			at.x += lerpf(-0.10 * knees, -0.62 if stiff > 0.0 else -0.44, tip)
			at.y = lerpf(at.y - 0.16 * knees * (1.0 - stiff), low, tip * tip)
			_add("hips", 6.0 * tip, 16.0 * tip * (1.0 - stiff), 82.0 * tip * tip + rock)
			_add("chest", 0, 0, (-16.0 * knees * (1.0 - tip) + 10.0 * sin(tip * PI)) * (1.0 - stiff))
			_add("head", 16.0 * tip, 20.0 * tip * (1.0 - stiff), -18.0 * knees * (1.0 - tip) + 10.0 * tip)
		"front":
			at.x += 0.06 * knees + 0.34 * tip
			at.y = lerpf(at.y - 0.34 * knees, low, tip * tip)
			_add("hips", -5.0 * tip, -14.0 * tip, -84.0 * tip * tip - rock)
			_add("spine", 0, 0, 12.0 * sin(tip * PI))
			_add("chest", 0, 0, -18.0 * knees * (1.0 - tip) + 4.0 * tip)
			_add("head", 0, 34.0 * tip, 24.0 * tip)
			_trail(0.86, tip)
		"kneel":
			var slump := _ease(0.25, 1.0, t)
			at.x += 0.10 * knees
			at.y = lerpf(at.y, (rest.shin_r as Vector3).y * 0.98 + 0.03, _ease(0.0, 0.42, t))
			_add("hips", 0, 0, -10.0 * slump)
			_add("spine", 4.0 * slump, 0, -20.0 * slump - rock)
			_add("chest", 5.0 * slump, 0, -26.0 * slump)
			_add("head", 8.0 * slump, 6.0 * slump, -34.0 * slump)
			_trail(0.42, _ease(0.05, 0.42, t))
		"sit":
			at.x += -0.26 * _ease(0.0, 0.5, t)
			at.y = lerpf(at.y, low, _ease(0.05, 0.50, t))
			_add("hips", 0, 0, 14.0 * tip + rock)
			_add("chest", 0, 0, -20.0 * _ease(0.4, 0.9, t))
			_add("head", 10.0 * tip, 0, -34.0 * _ease(0.45, 1.0, t))
		"sink":
			var s := _ease(0.0, 0.85, t)
			at.y = lerpf(at.y, low, s)
			_add("hips", 0, 40.0 * s, -8.0 * s)
			_add("chest", 14.0 * s, 0, -30.0 * s)
			_add("head", 16.0 * s, 0, -30.0 * s)
			_trail(0.34, s)
	return at

## Lets the feet drag behind a body that goes down forward or on its knees.
func _trail(back: float, k: float) -> void:
	for f in feet:
		var here := _to_local(f.at)
		var goal := Vector2(-back + 0.06 * f.side, f.home.y * 1.05)
		f.at = _to_world(here.lerp(goal, k * 0.35 if k < 1.0 else 1.0))
		f.pitch = lerpf(f.pitch, -82.0, k * 0.35)
		f.y = lerpf(f.y, 0.0, 0.3)

func _arms(dt: float, p: float, breathe: float) -> void:
	var swing: float = cos(p - 0.35) * lerpf(16.0, 40.0, run) * moving       # each arm swings against its own leg
	var r := Vector3(27.0, 0, -swing)
	var l := Vector3(27.0, 0, swing)
	var re := 14.0 + 58.0 * run * moving + maxf(0.0, -swing) * 0.5
	var le := 14.0 + 58.0 * run * moving + maxf(0.0, swing) * 0.5
	var twr := 0.0
	var twl := 0.0
	var go := run * moving
	match key if key == "mimi" else like:
		"mimi":                                             # the hands are put on the strings later, in _play
			r = Vector3(16.0, 0, 34.0)
			l = Vector3(16.0, 0, 34.0)
			re = 70.0
			le = 70.0
			var hit := _recoil()
			_add("spine", 0, 0, hit * 9.0)
			_add("chest", 0, sin(clock * 3.1) * 4.0 * (1.0 - go), hit * 7.0)
			_add("head", sin(clock * 3.1) * 5.0 * (1.0 - go), 0, hit * 8.0)
		"gennaro", "concetta":                              # hammer over the shoulder on the move
			r = Vector3(lerpf(18.0, 30.0, go), 0, lerpf(22.0, 34.0, go) - swing * 0.18)
			re = lerpf(74.0, 118.0, go)
		"pulcinella":
			r = Vector3(lerpf(10.0, 2.0, go), 0, lerpf(16.0, 2.0, go) - swing * 0.5)
			re = lerpf(60.0, 38.0, go)
			l = Vector3(6.0, 0, swing * 0.8)
			le = lerpf(24.0, 60.0, go)
		"nunzia":                                         # blades swept back, body low
			r = Vector3(lerpf(10.0, -4.0, go), 0, lerpf(20.0, -36.0, go) - swing * 0.45)
			l = Vector3(lerpf(10.0, -4.0, go), 0, lerpf(20.0, -36.0, go) + swing * 0.45)
			re = lerpf(64.0, 40.0, go)
			le = lerpf(64.0, 40.0, go)
		"pasquale":
			r = Vector3(17.0, 0, lerpf(34.0, 40.0, go) - swing * 0.55)
			re = lerpf(58.0, 50.0, go)
			l = Vector3(lerpf(34.0, 24.0, go), 0, lerpf(8.0, swing * 0.8, go))
			le = lerpf(82.0, 96.0, go)
		"rosaria":
			r = Vector3(17.0, 0, lerpf(34.0, 46.0, go) - swing * 0.22)
			re = lerpf(58.0, 48.0, go)
		"fiammetta":
			r = Vector3(lerpf(12.0, -10.0, go), 0, lerpf(26.0, -6.0, go) + breathe * 2.0)
			re = lerpf(60.0, 26.0, go)
			l = Vector3(lerpf(8.0, -14.0, go), 0, lerpf(20.0, -14.0, go) - breathe * 2.0)
			le = lerpf(64.0, 20.0, go)
		"carmela":                                        # loose arms, out for balance
			r.x = lerpf(20.0, -6.0, go)
			l.x = lerpf(20.0, -6.0, go)
		"gaetano":
			# Shouldered while firing, held low across the body while running
			var low := 1.0 - _aiming()
			var kick := _recoil()
			var big := 1.6
			r = Vector3(26.0, 0, lerpf(46.0, 12.0 - swing * 0.30, low) - kick * 24.0 * big)
			re = lerpf(72.0, 66.0, low) + kick * 26.0 * big
			l = Vector3(lerpf(32.0, 20.0, low), 0, lerpf(66.0, 34.0 - swing * 0.30, low) - kick * 12.0)
			twl = lerpf(-40.0, -26.0, low)
			le = lerpf(34.0, 62.0, low)
			_add("chest", 0, lerpf(-14.0, 0.0, low), kick * 10.0 * big)
			_add("spine", 0, 0, kick * 6.0 * big)
			_add("head", 0, lerpf(14.0, 0.0, low), -kick * 5.0 * big)
	if dashing:
		match String(st.dash):
			"charge":                                       # shoulder down, weapon over the other one
				r = Vector3(34.0, 0, 30.0)
				re = 122.0
				l = Vector3(46.0, 0, 66.0)
				le = 122.0
				_add("chest", 0, -34.0, 0)
				_add("head", 0, 28.0, 0)
			"pounce":
				var cut := _ease(0.45, 0.95, dash_u)
				r = Vector3(lerpf(-40.0, 20.0, cut), 0, lerpf(120.0, 58.0, cut))
				l = Vector3(lerpf(-40.0, 20.0, cut), 0, lerpf(120.0, 58.0, cut))
				re = lerpf(80.0, 10.0, cut)
				le = lerpf(80.0, 10.0, cut)
			"ride":                                         # hands on the bars
				r = Vector3(12.0, 0, 52.0)
				l = Vector3(12.0, 0, 52.0)
				re = 22.0
				le = 22.0
			"glide":
				r = Vector3(-26.0, 0, -34.0)
				l = Vector3(-26.0, 0, -34.0)
				re = 14.0
				le = 14.0
	# Attack, then cast, take over the arms
	r = r.lerp(Vector3(atk[RX], 0, atk[RZ]), atk_w)
	re = lerpf(re, atk[RE], atk_w)
	l = l.lerp(Vector3(atk[LX], 0, atk[LZ]), atk_w)
	le = lerpf(le, atk[LE], atk_w)
	r = r.lerp(Vector3(cst[RX], 0, cst[RZ]), cst_w)
	re = lerpf(re, cst[RE], cst_w)
	l = l.lerp(Vector3(cst[LX], 0, cst[LZ]), cst_w)
	le = lerpf(le, cst[LE], cst_w)
	if channeling:
		r = Vector3(8.0, 0, 62.0)
		re = 72.0 + sin(clock * 2.0) * 4.0
		l = Vector3(8.0, 0, 62.0)
		le = 72.0 + sin(clock * 2.0 + 0.6) * 4.0
		twl = 0.0
		_add("head", 0, 0, 9.0)
	if stunned:
		var loll := sin(clock * 2.6 - 0.8) * 8.0
		r = Vector3(24.0, 0, 6.0 + loll)
		l = Vector3(24.0, 0, 6.0 - loll)
		re = 12.0
		le = 12.0
	if dead_t >= 0.0:
		var f := _ease(0.0, 0.7, dead_t)
		var throw := sin(_ease(0.05, 0.6, dead_t) * PI)      # arms fly out as the body drops
		if String(st.fall) in ["back", "plank"]:
			r = r.lerp(Vector3(-46.0 - 14.0 * throw, 0, 30.0 + 60.0 * throw), f)
			l = l.lerp(Vector3(-52.0 - 14.0 * throw, 0, 22.0 + 70.0 * throw), f)
		elif String(st.fall) == "front":
			r = r.lerp(Vector3(-30.0, 0, 120.0), f)
			l = l.lerp(Vector3(-34.0, 0, 96.0), f)
		else:
			r = r.lerp(Vector3(8.0, 0, 34.0), f)
			l = l.lerp(Vector3(10.0, 0, 26.0), f)
		re = lerpf(re, 24.0, f)
		le = lerpf(le, 30.0, f)
	if party_w > 0.01:
		var beat := sin(clock * 10.0)
		if party < 0:                                    # arms hang, eyes on the ground
			r = r.lerp(Vector3(20.0, 0, 8.0), party_w)
			l = l.lerp(Vector3(20.0, 0, 8.0), party_w)
			re = lerpf(re, 10.0, party_w)
			le = lerpf(le, 10.0, party_w)
			_add("spine", 0, 0, -9.0 * party_w)
			_add("chest", 0, 0, -13.0 * party_w)
			_add("head", 0, sin(clock * 1.9) * 14.0 * party_w, -24.0 * party_w)
		else:                                            # both hands in the air
			_add("spine", beat * 4.0 * party_w, 0, 4.0 * party_w)
			_add("head", 0, 0, 12.0 * party_w)
			if key != "mimi":
				r = r.lerp(Vector3(-22.0 + beat * 9.0, 0, 158.0), party_w)
				l = l.lerp(Vector3(-22.0 - beat * 9.0, 0, 158.0), party_w)
				re = lerpf(re, 26.0 + beat * 12.0, party_w)
				le = lerpf(le, 26.0 - beat * 12.0, party_w)
	_add("arm_r", r.x + breathe * 0.8, twr, r.z)
	_add("fore_r", 0, 0, re)
	_add("arm_l", -l.x - breathe * 0.8, twl, l.z)
	_add("fore_l", 0, 0, le)
	_add("hand_r", 0, 0, 0)
	_add("hand_l", 0, 0, 0)

## 1 while a gun is at the shoulder, falling to a ready position between shots and to the hip when moving on.
func _aiming() -> float:
	if dead_t >= 0.0:
		return 0.0
	var keep := 1.1 - 0.75 * moving
	var up := maxf(_ease(0.0, swing_wind * 0.5, swing_t) * (1.0 - _ease(swing_wind + keep * 0.7, swing_wind + keep, swing_t)), _ease(0.0, cast_len * 0.5, cast_t) * (1.0 - _ease(cast_len + keep * 0.6, cast_len + keep * 0.9, cast_t)))
	return maxf(up, 0.8 if dashing and String(st.dash) == "hop" else 0.0)

func _recoil() -> float:
	var a := _ease(swing_wind * 0.98, swing_wind + 0.03, swing_t) * (1.0 - _ease(swing_wind + 0.05, swing_wind + 0.30, swing_t))
	var c := _ease(cast_len * 0.98, cast_len + 0.03, cast_t) * (1.0 - _ease(cast_len + 0.06, cast_len + 0.42, cast_t)) * (1.9 if cast_slot == 3 else 1.3)
	if cast_kind == "buff":
		c = 0.0
	return maxf(a, c) if dead_t < 0.0 else 0.0

## The weapon is aimed in body space, so it stays level or upright however the arm is bent.
func _prop(dt: float) -> void:
	if hold == "beast":
		return
	var go := run * moving
	var step := sin(phase * TAU * 2.0) * 4.0 * moving
	var sway := sin(clock * 1.6) * 2.0 + step
	var e := Vector3.ZERO
	match like:
		"gennaro", "concetta": e = Vector3(0, lerpf(-12.0, -6.0, go), lerpf(58.0, 142.0, go) + sway)
		"pulcinella": e = Vector3(0, -14.0, lerpf(40.0, -24.0, go) + sway * 1.5 - cos(phase * TAU) * 22.0 * go)
		"nunzia": e = Vector3(0, 0, lerpf(14.0, -150.0, go) + sway)
		"pasquale": e = Vector3(sway * 0.6, 0, -4.0 + sin(phase * TAU) * 14.0 * go + sway * 0.5)
		"rosaria": e = Vector3(sway * 0.6, 0, lerpf(-4.0, -16.0, go) + sway)
		"fiammetta": e = Vector3(0, 0, lerpf(-8.0, 60.0, go) + sway)
		"gaetano":
			var low := 1.0 - _aiming()
			e = Vector3(0, lerpf(0.0, 24.0 + sin(phase * TAU) * 7.0 * go, low), lerpf(0.0, -20.0 + sway, low) + _recoil() * 24.0 + 34.0 * cst_lob())
	if hold != "aim":
		if dashing and String(st.dash) == "charge":
			e = Vector3(0, -6.0, 150.0)
		e = Vector3(e.x, lerpf(lerpf(e.y, atk[PY], atk_w), cst[PY], cst_w), lerpf(lerpf(e.z, atk[PZ], atk_w), cst[PZ] + (0.0 if hold != "heavy" else 20.0), cst_w))
	if party_w > 0.01:
		e = e.lerp(Vector3(0, 0, 74.0 + sin(clock * 10.0) * 10.0) if party > 0 else Vector3(0, -10.0, -52.0), party_w)
	if dead_t >= 0.0:
		e = e.lerp(Vector3(70.0, 30.0, 88.0) if String(st.fall) in ["back", "plank", "front"] else Vector3(20.0, -30.0, -20.0 if hold != "staff" else -70.0), _ease(0.1, 0.8, dead_t))
	var hand := sk.get_bone_global_pose(id.hand_r).basis.get_rotation_quaternion()
	var goal := hand.inverse() * Basis.from_euler(e * (PI / 180.0)).get_rotation_quaternion()
	now["prop"] = (now["prop"] as Quaternion).slerp(goal, 1.0 - exp(-dt * 90.0))
	sk.set_bone_pose_rotation(id.prop, now["prop"])

## A lobbed shot is fired with the barrel up.
func cst_lob() -> float:
	return _ease(0.0, cast_len * 0.6, cast_t) * (1.0 - _ease(cast_len + 0.1, cast_len + 0.5, cast_t)) if cast_kind == "blast" and dead_t < 0.0 else 0.0

## Two-handed weapons: solves the left arm so its hand really holds the stock or haft. `off_grip` fades it in and out.
const OFF_GRIP := {"gaetano": Vector3(0.34, -0.02, -0.03), "gennaro": Vector3(0.26, 0.08, -0.03), "concetta": Vector3(0.22, 0.07, -0.03)}

func _second_hand(dt: float) -> void:
	if not OFF_GRIP.has(like):
		return
	var goal := 1.0
	if hold == "heavy":
		goal = 1.0 if atk_w > 0.05 and swing_t < swing_wind + 0.24 else 0.0
		if cst_w > 0.05:
			goal = 1.0 if cast_kind in ["cone", "zone"] else 0.0
	if dead_t >= 0.0 or stunned or channeling or party != 0:
		goal = 0.0
	off_grip = lerpf(off_grip, goal, 1.0 - exp(-dt * 22.0))
	if off_grip < 0.02:
		return
	_reach("l", sk.get_bone_global_pose(id.prop) * (OFF_GRIP[like] as Vector3), off_grip)

## Bends one arm so that its palm is at `hold_at`. The elbow goes toward `pole`: down and out, unless told otherwise.
func _reach(q: String, hold_at: Vector3, weight: float, pole := Vector3(-0.25, -1.0, -0.55)) -> void:
	var arm: String = "arm_" + q
	var fore: String = "fore_" + q
	var g_arm := sk.get_bone_global_pose(id[arm])
	var up_rest: Vector3 = rest[fore] - rest[arm]
	var lo_rest: Vector3 = (rest["hand_" + q] - rest[fore]) * 1.28          # to the middle of the palm
	var l1 := up_rest.length()
	var l2 := lo_rest.length()
	var d := hold_at - g_arm.origin
	var dist := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995)
	var dir := d.normalized()
	pole = (pole - dir * pole.dot(dir)).normalized()
	var a := acos(clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0))
	var elbow := g_arm.origin + (dir * cos(a) + pole * sin(a)) * l1
	var q_up := Quaternion(up_rest.normalized(), (elbow - g_arm.origin).normalized())
	var q_lo := Quaternion(lo_rest.normalized(), (g_arm.origin + dir * dist - elbow).normalized())
	var q_par := sk.get_bone_global_pose(id.chest).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(id[arm], (now[arm] as Quaternion).slerp(q_par.inverse() * q_up, weight))
	sk.set_bone_pose_rotation(id[fore], (now[fore] as Quaternion).slerp(q_up.inverse() * q_lo, weight))

const ASIDE := Vector3(0.0, 0.0, 0.30)

## The mandolin hangs on Mimi's chest, not in a hand: neck out to the left, one hand on the frets, the other across the strings.
func _play(dt: float) -> void:
	off_grip = lerpf(off_grip, 0.0 if dead_t >= 0.0 or stunned else 1.0, 1.0 - exp(-dt * 14.0))
	var home: Vector3 = sk.get_bone_rest(id.prop).origin
	# In the sculpt it lies beside the hand (ASIDE), so that the hand is all there. Let go of, it hangs from the fist.
	home += (now["prop"] as Quaternion) * (Vector3(0.0, 0.10, 0.0) - ASIDE)
	if off_grip < 0.02:
		sk.set_bone_pose_position(id.prop, home)
		return
	var neck := Vector3(0.22, 0.42, -1.0).normalized()
	var face := Vector3(1.0, 0.22, 0.0)
	face = (face - neck * face.dot(neck)).normalized()
	var held := sk.get_bone_global_pose(id.chest) * Transform3D(Basis(neck, face, neck.cross(face)), Vector3(0.085, -0.17, 0.05))
	# Idling he picks; for a shot he lifts his hand high and strikes right across
	var load_ := _aiming() * (1.0 - _ease(swing_wind * 0.70, swing_wind, swing_t) * (1.0 - _ease(cast_len * 0.7, cast_len, cast_t)))
	var strum := lerpf(sin(clock * 15.0) * 0.030, -0.15, load_) + _recoil() * 0.12
	_reach("r", held * Vector3(0.03, 0.215 + load_ * 0.05, strum - 0.01), off_grip, Vector3(0.05, 0.10, 1.0))
	_reach("l", held * Vector3(0.42 + 0.05 * sin(clock * 3.7), 0.12, 0.03), off_grip)
	var want_at := sk.get_bone_global_pose(id.hand_r).affine_inverse() * held * Transform3D(Basis.IDENTITY, -ASIDE)
	sk.set_bone_pose_position(id.prop, home.lerp(want_at.origin, off_grip))
	sk.set_bone_pose_rotation(id.prop, (now["prop"] as Quaternion).slerp(want_at.basis.get_rotation_quaternion(), off_grip))

# ---------------------------------------------------------------- Ciuccio, on four legs

func _beast(dt: float) -> void:
	var p := phase * TAU
	var w := swing_wind
	var load_ := 0.0
	var hit := 0.0
	if dead_t < 0.0 and swing_t < w + swing_rest:
		load_ = _ease(0.0, w * 0.55, swing_t) * (1.0 - _ease(w * 0.62, w, swing_t))
		hit = pow(clampf((swing_t / w - 0.62) / 0.38, 0.0, 1.0), 2.0) * (1.0 - _ease(w + 0.08, w + swing_rest, swing_t))
	var cl := 0.0
	var ch := 0.0
	if dead_t < 0.0 and cast_t < cast_len + 0.5:
		cl = _ease(0.0, cast_len * 0.6, cast_t) * (1.0 - _ease(cast_len * 0.7, cast_len, cast_t))
		ch = _ease(cast_len * 0.7, cast_len, cast_t) * (1.0 - _ease(cast_len + 0.12, cast_len + 0.48, cast_t))
	var turn_side := 1.0 if swing_n % 2 == 0 else -1.0
	var still := 1.0 - moving
	var breathe := sin(clock * 1.5)
	var fast := 1.0 if dashing else 0.0
	var lean: float = _spring("lean", 0.0, dt, 110.0, 12.0) * 0.35
	var bank: float = _spring("bank", clampf(-turn * 2.2, -12.0, 12.0) * moving, dt, 80.0, 10.0)
	var com: float = clampf(springs.com_x.x, -0.10, 0.10)
	var bound := sin(p) * fast                                            # a gallop folds and stretches the back
	var fall := _ease(0.0, 0.8, dead_t) if dead_t >= 0.0 else 0.0
	var rear: float = 11.0 * load_ + 16.0 * cl * (1.4 if cast_slot == 3 else 1.0)
	var hips_at: Vector3 = rest.hips + Vector3(com + 0.16 * hit - 0.10 * load_, (absf(sin(p)) - 0.6) * float(st.bounce) * 1.6 * moving + breathe * 0.006 - 0.05 * load_ - 0.07 * landed + bound * 0.05, 0)
	if dead_t >= 0.0:
		var front := _ease(0.0, 0.35, dead_t)
		var roll := _ease(0.22, 0.85, dead_t)
		hips_at.y = lerpf(hips_at.y, 0.34, roll)
		_add("hips", 82.0 * roll, 0, -16.0 * front * (1.0 - roll))
		_add("neck", 0, 18.0 * roll, -30.0 * front + 6.0 * roll)
		_add("head", 0, 0, 14.0 * roll)
		for f in feet:
			f.y = lerpf(f.y, (0.42 if f.side < 0.0 else 0.06) * roll, 0.3)
			f.at = _to_world(_to_local(f.at).lerp(Vector2(f.home.x * 0.8 + 0.1, 0.85), 0.16 * roll))
	sk.set_bone_pose_position(id.hips, hips_at)
	var look_c := clampf(rad_to_deg(look), -70.0, 70.0)
	_add("hips", bank * 0.6, 0, sin(p * 2.0) * 1.8 * moving + rear * (1.0 - fall) + bound * 9.0 - lean)
	_add("spine", bank * 0.4, clampf(turn * 4.0, -16.0, 16.0), -sin(p * 2.0) * 2.4 * moving + rear * 0.2 - bound * 9.0)
	_add("chest", 0, clampf(turn * 4.0, -16.0, 16.0) + look_c * 0.08, breathe * 0.8 - bound * 7.0 - 6.0 * hit)
	# Head down and through for the antlers, then a toss
	_add("neck", 10.0 * hit * turn_side, sin(clock * 0.4) * 10.0 * still + look_c * 0.30 - 20.0 * load_ * turn_side + 16.0 * hit * turn_side, sin(p * 2.0 + 0.7) * 5.0 * moving - (10.0 * run + 22.0 * fast) * moving + 16.0 * load_ - 40.0 * hit + 22.0 * cl - 20.0 * ch - rear * 0.8)
	_add("head", sin(clock * 0.7) * 3.0 - 16.0 * hit * turn_side, sin(clock * 0.4 + 0.5) * 14.0 * still + look_c * 0.40 + 14.0 * hit * turn_side, -sin(p * 2.0 + 0.7) * 4.0 * moving + (6.0 * run + 10.0 * fast) * moving - 6.0 * load_ - 14.0 * hit + 14.0 * ch)
	var hz := clampf(_spring("hit_z", 0.0, dt, 170.0, 15.0), -26.0, 26.0)
	var hx := clampf(_spring("hit_x", 0.0, dt, 170.0, 15.0), -18.0, 18.0)
	_spring("hit_y", 0.0, dt, 170.0, 15.0)
	_add("chest", hx * 0.5, 0, hz * 0.3)
	_add("neck", hx * 0.8, hx * 0.6, hz * 0.9)
	if stunned and dead_t < 0.0:
		_add("neck", sin(clock * 2.6) * 14.0, 0, -28.0)
		_add("head", sin(clock * 2.6 - 0.8) * 16.0, 0, -8.0)
	if channeling:
		_add("neck", 0, 0, 18.0)
	if party_w > 0.01:                                       # one long bray, or none at all
		_add("neck", 0, 0, (26.0 + sin(clock * 10.0) * 9.0 if party > 0 else -30.0) * party_w)
		_add("head", 0, 0, (16.0 if party > 0 else -12.0) * party_w)
	_add("prop", 0, 0, -10.0 * cl - 12.0 * load_)
	_add("hair", 0, 0, _spring("moss", -speed * 5.0 + sin(clock * 2.0) * 4.0, dt, 50.0, 4.0))
	_add("skirt_b", sin(clock * 2.3) * 12.0 + bank, 0, _spring("tail", -speed * 5.0 - 30.0 * load_, dt, 60.0, 5.0))
