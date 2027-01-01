extends RefCounted

const EVENTS := {
	"squeeze": ["pressure","bubbles"], "burst": ["cavitation","sonar"],
	"uncoil": ["pressure","bubbles"], "snap": ["whip","bubbles","cavitation"],
	"off": ["extinct","pressure"], "on": ["ignite","bubbles"],
	"goal": ["cavitation","extinct"], "paddle": ["bubbles","pressure"]
}
