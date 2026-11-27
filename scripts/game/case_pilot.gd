class_name CasePilot
extends RefCounted
## The reference player: turns the object to each side, taps every detail,
## tries every clue card on every candidate, and names the one they all fit.
## Used by the tests, the content report and the screenshot bot; it only
## does what a player could, through the same actions.


## Turns the object so the given side faces the player squarely.
static func face(c: CaseFile, side: String) -> void:
	var target := 0.0 if side == "front" else 180.0
	c.turn(wrapf(target - float(c.s["angle"]), -180.0, 180.0))


## Solves the case completely. Returns the propose() result.
static func solve(c: CaseFile) -> Dictionary:
	for side in ["front", "back"]:
		face(c, side)
		for id in c.detail_ids():
			if c.can_tap(str(id)) and not c.is_found(str(id)):
				c.discover(str(id))
	for id in c.s["found"]:
		for r in c.candidates():
			c.link(str(id), str(r))
	var best := ""
	for r in c.candidates():
		if c.evidence_for(str(r)).size() == c.s["found"].size():
			best = str(r)
	return c.propose(best)
