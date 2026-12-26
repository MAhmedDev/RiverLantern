class_name RigStyle extends RefCounted
## What makes each hero move like themselves: gait, stance, strikes, casts and endings. view/rig.gd holds the maths.
## Angles are degrees in body space and do not depend on how a model was posed when it was sculpted.

## hold: kind of weapon. carry: how it travels when running. stride: ground covered by one full cycle, in leg lengths. duty: share of it a foot is down.
## bounce, sway (side to side), lean (degrees forward at a run), twist (hips), lift (how high feet swing), wide (stance width),
## toe (feet turned out), front and back (where the feet stand at rest), crouch, fall (how the hero dies), dash (how it dashes).
const STYLE := {
	"gennaro": {"hold": "heavy", "carry": "shoulder", "stride": 2.45, "duty": 0.50, "bounce": 0.050, "sway": 0.055, "lean": 9.0, "twist": 8.0, "lift": 0.24, "wide": 1.20, "toe": 16.0, "front": 0.13, "back": -0.13, "crouch": 0.035, "fall": "kneel", "dash": "charge"},
	"concetta": {"hold": "heavy", "carry": "shoulder", "stride": 2.65, "duty": 0.43, "bounce": 0.040, "sway": 0.030, "lean": 15.0, "twist": 12.0, "lift": 0.30, "wide": 1.25, "toe": 14.0, "front": 0.17, "back": -0.14, "crouch": 0.03, "fall": "front", "dash": "charge"},
	"pulcinella": {"hold": "heavy", "carry": "pendulum", "stride": 1.95, "duty": 0.52, "bounce": 0.040, "sway": 0.075, "lean": 5.0, "twist": 6.0, "lift": 0.11, "wide": 1.10, "toe": 20.0, "front": 0.09, "back": -0.10, "crouch": 0.02, "fall": "sit", "dash": "charge"},
	"nunzia": {"hold": "knives", "carry": "swept", "stride": 3.05, "duty": 0.35, "bounce": 0.035, "sway": 0.012, "lean": 30.0, "twist": 13.0, "lift": 0.36, "wide": 1.45, "toe": 14.0, "front": 0.20, "back": -0.16, "crouch": 0.045, "fall": "back", "dash": "ride"},
	"fiammetta": {"hold": "wand", "carry": "trail", "stride": 1.80, "duty": 0.54, "bounce": 0.006, "sway": 0.018, "lean": 9.0, "twist": 5.0, "lift": 0.10, "wide": 0.90, "toe": 6.0, "front": 0.06, "back": -0.06, "crouch": 0.0, "fall": "sink", "dash": "glide"},
	"pasquale": {"hold": "staff", "carry": "cane", "stride": 2.10, "duty": 0.46, "bounce": 0.028, "sway": 0.014, "lean": 3.0, "twist": 11.0, "lift": 0.21, "wide": 0.85, "toe": 18.0, "front": 0.08, "back": -0.07, "crouch": 0.0, "fall": "plank", "dash": "glide"},
	"rosaria": {"hold": "staff", "carry": "lamp", "stride": 1.95, "duty": 0.46, "bounce": 0.026, "sway": 0.022, "lean": 12.0, "twist": 9.0, "lift": 0.20, "wide": 1.00, "toe": 8.0, "front": 0.10, "back": -0.09, "crouch": 0.02, "fall": "kneel", "dash": "glide"},
	"carmela": {"hold": "kick", "carry": "free", "stride": 2.80, "duty": 0.38, "bounce": 0.036, "sway": 0.016, "lean": 22.0, "twist": 12.0, "lift": 0.34, "wide": 1.25, "toe": 14.0, "front": 0.17, "back": -0.14, "crouch": 0.02, "fall": "back", "dash": "hop"},
	"gaetano": {"hold": "aim", "carry": "gun", "stride": 2.25, "duty": 0.47, "bounce": 0.046, "sway": 0.050, "lean": 11.0, "twist": 9.0, "lift": 0.24, "wide": 1.25, "toe": 26.0, "front": 0.11, "back": -0.12, "crouch": 0.05, "fall": "front", "dash": "charge"},
	"ciuccio": {"hold": "beast", "carry": "", "stride": 2.55, "duty": 0.46, "bounce": 0.035, "sway": 0.0, "lean": 0.0, "twist": 0.0, "lift": 0.24, "wide": 1.0, "toe": 0.0, "front": 0.0, "back": 0.0, "crouch": 0.0, "fall": "side", "dash": "gallop"},
	"totonno": {"hold": "heavy", "carry": "shoulder", "stride": 2.30, "duty": 0.50, "bounce": 0.055, "sway": 0.065, "lean": 14.0, "twist": 9.0, "lift": 0.26, "wide": 1.25, "toe": 20.0, "front": 0.14, "back": -0.14, "crouch": 0.05, "fall": "front", "dash": "charge"},
	"munaciello": {"hold": "knives", "carry": "swept", "stride": 2.70, "duty": 0.36, "bounce": 0.060, "sway": 0.030, "lean": 26.0, "twist": 16.0, "lift": 0.34, "wide": 1.35, "toe": 24.0, "front": 0.12, "back": -0.12, "crouch": 0.05, "fall": "sink", "dash": "pounce"},
	"assunta": {"hold": "staff", "carry": "cane", "stride": 1.60, "duty": 0.52, "bounce": 0.022, "sway": 0.045, "lean": 8.0, "twist": 12.0, "lift": 0.09, "wide": 1.05, "toe": 12.0, "front": 0.05, "back": -0.08, "crouch": 0.02, "fall": "kneel", "dash": "glide"},
	"mimi": {"hold": "aim", "carry": "strum", "stride": 2.55, "duty": 0.42, "bounce": 0.050, "sway": 0.022, "lean": 12.0, "twist": 14.0, "lift": 0.30, "wide": 1.15, "toe": 20.0, "front": 0.14, "back": -0.12, "crouch": 0.02, "fall": "back", "dash": "hop"},
	"sasa": {"hold": "staff", "carry": "lamp", "stride": 2.15, "duty": 0.46, "bounce": 0.048, "sway": 0.040, "lean": 9.0, "twist": 10.0, "lift": 0.24, "wide": 1.10, "toe": 18.0, "front": 0.10, "back": -0.10, "crouch": 0.03, "fall": "sit", "dash": "glide"},
}

## How each hero stands when nothing calls: what the free hand is doing and how the body goes with it. l, r: [bone, where the palm is from it in metres
## (forward, up, right), which way the elbow points, how the wrist is bent]. wag: how far that hand moves to and fro, beat: how fast, rest: share of the
## time it is still. tw: chest turned, fold: bent forward, side: leaning over, nod: chin down, tilt: head to one side, hip: weight on the right (+) or left leg.
const IDLE := {
	"gennaro": {"l": ["hips", Vector3(0.06, 0.13, -0.30), Vector3(-0.35, 0.10, -1.0), Vector3(0, 0, 30)], "tw": -8.0, "fold": -7.0, "nod": 4.0, "tilt": 0.0, "hip": 0.03},
	"concetta": {"l": ["chest", Vector3(0.31, 0.13, -0.17), Vector3(0.0, -1.0, -0.35), Vector3(0, 0, 10)], "wag": Vector3(0.0, 0.0, 0.045), "beat": 9.0, "rest": 0.45, "tw": 10.0, "fold": 9.0, "nod": 6.0, "tilt": -4.0, "hip": -0.02},
	"totonno": {"l": ["chest", Vector3(0.33, -0.04, -0.26), Vector3(-0.1, -1.0, -0.6), Vector3(0, 0, 0)], "wag": Vector3(0.02, 0.03, 0.0), "beat": 4.0, "rest": 0.6, "tw": -6.0, "fold": -5.0, "nod": -5.0, "tilt": 5.0, "hip": 0.02},
	"nunzia": {"l": ["hips", Vector3(0.16, 0.14, -0.23), Vector3(-0.6, 0.0, -1.0), Vector3(0, 0, 10)], "tw": 14.0, "fold": 12.0, "side": 3.0, "nod": -4.0, "tilt": -7.0, "hip": 0.045},
	"fiammetta": {"l": ["chest", Vector3(0.165, 0.10, -0.06), Vector3(-0.1, -0.7, -1.0), Vector3(0, 0, 18)], "tw": -16.0, "fold": -7.0, "side": -3.0, "nod": -9.0, "tilt": 6.0, "hip": -0.02},
	"pasquale": {"l": ["hips", Vector3(-0.17, 0.12, -0.03), Vector3(-0.7, 0.0, -1.0), Vector3(0, 0, 0)], "tw": 7.0, "fold": 6.0, "nod": 11.0, "tilt": 3.0, "hip": 0.0},
	"assunta": {"l": ["hips", Vector3(0.36, 0.08, -0.22), Vector3(-0.4, 0.2, -1.0), Vector3(0, 0, -20)], "wag": Vector3(0.0, 0.035, 0.0), "beat": 7.0, "rest": 0.55, "tw": -12.0, "fold": 9.0, "side": -3.0, "nod": -6.0, "tilt": 9.0, "hip": 0.03},
	"carmela": {"l": ["hips", Vector3(0.03, 0.12, -0.19), Vector3(-0.35, 0.15, -1.0), Vector3(0, 0, 35)], "r": ["hips", Vector3(0.03, 0.12, 0.19), Vector3(-0.35, 0.15, 1.0), Vector3(0, 0, 35)], "tw": -5.0, "fold": -6.0, "nod": -3.0, "tilt": 0.0, "hip": 0.04},
	"gaetano": {"tw": -10.0, "fold": -9.0, "side": 2.0, "nod": 5.0, "tilt": -6.0, "hip": -0.03},
	"rosaria": {"l": ["hips", Vector3(0.05, 0.13, -0.18), Vector3(-0.5, 0.0, -1.0), Vector3(0, 0, 35)], "tw": 8.0, "fold": -3.0, "side": -5.0, "nod": 0.0, "tilt": 11.0, "hip": -0.055},
	"pulcinella": {"l": ["chest", Vector3(0.36, -0.03, -0.20), Vector3(-0.1, -1.0, -0.7), Vector3(0, 0, 45)], "wag": Vector3(0.03, 0.055, 0.0), "beat": 11.0, "rest": 0.4, "tw": -4.0, "fold": 12.0, "nod": -14.0, "tilt": -8.0, "hip": 0.0},
	"mimi": {"tw": 12.0, "fold": -9.0, "side": 4.0, "nod": 2.0, "tilt": -9.0, "hip": 0.05},
	"sasa": {"l": ["head", Vector3(0.17, -0.01, -0.155), Vector3(-0.1, -0.7, -1.0), Vector3(0, 0, 0)], "wag": Vector3(0.012, 0.0, 0.0), "beat": 6.0, "rest": 0.5, "tw": -18.0, "fold": 5.0, "side": -4.0, "nod": -12.0, "tilt": -5.0, "hip": 0.03},
}

## One pose of the upper body. Arms: x closes the arm to the body, z swings it forward, e bends the elbow (r right, l left).
## pz, py: weapon pitch and heading. tw: torso turn (+ right shoulder forward). fold: torso bend. side: torso tilt.
## px: weight forward. drop: knees. step: how far the leading foot steps in.
enum {RX, RZ, RE, LX, LZ, LE, PZ, PY, TW, FOLD, SIDE, PX, DROP, STEP, N}
## Heroes who carry their things and strike the way another one does.
const LIKE := {"totonno": "concetta", "munaciello": "nunzia", "assunta": "pasquale", "mimi": "gaetano", "sasa": "rosaria"}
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
## Held while the match ends: raised in triumph, or let down.
const ENDS := {
	"won": [-14, 164, 22, -18, 138, 46, 70, 0, 6, -14, 0, 0.0, -0.02, 0.0],
	"lost": [24, 8, 16, 24, 6, 14, -30, 0, 0, 26, 0, 0.0, 0.05, 0.0],
}
