extends RefCounted

const EVENTS := {
	"motor": ["rotor","steel"], "slice": ["steel","liquid","rotor"],
	"pump": ["valve","liquid"], "hiss": ["hydraulic","valve"],
	"blast": ["steel","slam","liquid"], "flood": ["liquid","valve"],
	"sink": ["liquid","valve"], "spray": ["valve","liquid"],
	"goal": ["slam","steel"], "paddle": ["liquid","steel"]
}
