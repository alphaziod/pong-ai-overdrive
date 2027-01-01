extends RefCounted

# Per-clip trims in dB. The paddle already contributes a hit and a material layer.
const EVENTS := {
	"squeeze": {"pressure": -12, "bubbles": -8},
	"burst": {"cavitation": -7, "sonar": -11},
	"uncoil": {"pressure": -12, "bubbles": -8},
	"snap": {"whip": -6, "bubbles": -11, "cavitation": -10},
	"off": {"extinct": -10, "pressure": -14},
	"on": {"ignite": -9, "bubbles": -11},
	"goal": {"cavitation": -10, "extinct": -13}
}
