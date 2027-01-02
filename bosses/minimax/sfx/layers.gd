extends RefCounted

# Motor and blade overlap. Leave the sustained rotor under the two cut transients.
const EVENTS := {
	"motor": {"rotor": -22, "steel": -7},
	"slice": {"steel": -6, "liquid": -8},
	"pump": {"valve": -10, "liquid": -9},
	"hiss": {"steel": -5, "liquid": -6, "hydraulic": -9},
	"blast": {"slam": -3, "liquid": -3, "steel": -5, "valve": -8},
	"flood": {"liquid": -7, "valve": -12},
	"sink": {"liquid": -9, "valve": -14},
	"spray": {"valve": -11, "liquid": -8},
	"goal": {"slam": -11, "steel": -10},
	"paddle": {"liquid": -16, "steel": -14}
}
