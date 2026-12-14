class_name Moods
extends RefCounted

# How a feeling looks on a Figure: the face, the tilt of the head and what the arms do.
#
# brows is how far they go up, then how far their inside ends come down. eyes is how they're drawn and gaze is where they look:
# across, then up. head is a nod down, a turn and a lean over. Hands are where each one goes: out from the middle of them, up and
# forward, for the man's build. elbows is which way they point, the same way. moves is what happens over and over: see Figure.

const PLAIN := "plain"
const REST := Vector3(0.335, 0.85, 0.05)
const OUT := Vector3(1.0, -0.2, -0.5)
const HIPS := Vector3(0.215, 1.0, 0.07)

const ALL := {
	"plain": {"name": "Plain", "brows": Vector2(0.0, 0.0), "eyes": "open", "mouth": "plain", "head": Vector3.ZERO, "right": REST, "left": REST},
	"happy": {"name": "Happy", "brows": Vector2(0.012, -0.12), "eyes": "open", "mouth": "smile", "head": Vector3(-0.05, 0.0, 0.1), "right": Vector3(0.47, 1.72, 0.12), "left": REST,
		"elbows": Vector3(1.0, -0.9, -0.1), "moves": "wave"},
	"laugh": {"name": "Laughing", "brows": Vector2(0.018, -0.16), "eyes": "shut_up", "mouth": "grin", "head": Vector3(-0.2, 0.0, -0.06), "right": Vector3(0.07, 1.1, 0.2), "left": Vector3(0.09, 1.04, 0.19),
		"elbows": Vector3(1.0, -0.2, -0.2), "moves": "shake"},
	"surprised": {"name": "Surprised", "brows": Vector2(0.036, -0.1), "eyes": "wide", "mouth": "oh", "head": Vector3(-0.08, 0.0, 0.0), "right": Vector3(0.175, 1.5, 0.12), "left": Vector3(0.175, 1.5, 0.12),
		"elbows": Vector3(0.6, -1.0, 0.3)},
	"sad": {"name": "Sad", "brows": Vector2(0.008, -0.42), "eyes": "open", "gaze": Vector2(0.0, -0.009), "mouth": "frown", "head": Vector3(0.22, 0.0, 0.07), "right": Vector3(0.05, 0.92, 0.16), "left": Vector3(0.05, 0.9, 0.17),
		"elbows": Vector3(1.0, -0.5, -0.4), "moves": "sigh"},
	"angry": {"name": "Angry", "brows": Vector2(-0.014, 0.42), "eyes": "narrow", "mouth": "grit", "head": Vector3(0.1, 0.0, 0.0), "right": HIPS, "left": HIPS, "elbows": OUT},
	"thinking": {"name": "Thinking", "brows": Vector2(0.01, 0.1), "lifts": 0.026, "eyes": "open", "gaze": Vector2(0.011, 0.009), "mouth": "aside", "head": Vector3(-0.04, 0.16, 0.12), "right": Vector3(0.035, 1.47, 0.185),
		"left": Vector3(-0.12, 1.14, 0.2), "elbows": Vector3(0.5, -1.0, 0.2)},
	"unsure": {"name": "Unsure", "brows": Vector2(0.014, -0.3), "eyes": "open", "gaze": Vector2(-0.012, 0.0), "mouth": "wobble", "head": Vector3(0.02, -0.12, 0.13), "right": Vector3(0.5, 1.24, 0.22), "left": Vector3(0.5, 1.24, 0.22),
		"elbows": Vector3(0.2, -1.0, -0.4), "moves": "shrug"},
	"tired": {"name": "Tired", "brows": Vector2(-0.004, -0.16), "eyes": "half", "mouth": "flat", "head": Vector3(0.12, 0.0, -0.13), "right": Vector3(0.145, 1.5, 0.15), "left": REST,
		"elbows": Vector3(0.7, -1.0, 0.2), "moves": "sigh"},
	"cheeky": {"name": "Cheeky", "brows": Vector2(0.004, 0.06), "lifts": 0.03, "eyes": "open", "gaze": Vector2(0.008, 0.0), "mouth": "smirk", "head": Vector3(0.02, -0.1, -0.11), "right": HIPS, "left": REST, "elbows": OUT},
}
# The ones on the wheel, from the top and round.
const WHEEL := ["happy", "laugh", "cheeky", "surprised", "thinking", "unsure", "sad", "angry"]
