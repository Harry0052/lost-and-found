extends TestCase
## The case rules: the blueprint tests that live in the rules (T01-T05; T05's
## restart is also walked through the real screens in test_flow.gd, and T06 is
## checked on every label the play-test bot sees) and the content itself -
## every case is solvable, needs its evidence, and teaches when guessed wrong.


func _db() -> Dictionary:
	return GameData.db()


func _desk() -> Desk:
	return Desk.new(_db(), (Progress.DEFAULTS["desk"] as Dictionary).duplicate(true))


func _case(id: String) -> CaseFile:
	var desk := _desk()
	return CaseFile.new(_db(), desk.case_def(id), CaseFile.fresh_state(id))


func test_the_content_matches_the_blueprint() -> void:
	var cases: Array = _db()["cases"]["cases"]
	eq(cases.size(), 8, "eight stories")
	var reveal := 0
	for c in cases:
		eq((c["details"] as Array).size(), 3, "%s: three details to find" % str(c["id"]))
		ge((c["candidates"] as Array).size(), 3, "%s: at least three candidates" % str(c["id"]))
		ok(not str(c["memory"]).is_empty(), "%s: a reunion memory" % str(c["id"]))
		if c.has("reveal"):
			reveal += 1
	eq(reveal, 1, "one cross-case character reveal")
	ge((_db()["tuning"]["skins"] as Array).size(), 2, "desk skins")
	eq((_db()["residents"]["connections"] as Dictionary).size() - 1, 8, "a connection revealed by every case")


func test_every_case_is_well_made() -> void:
	for c in _db()["cases"]["cases"]:
		var cf := _case(str(c["id"]))
		var owner := str(c["owner"])
		ok(cf.candidates().has(owner), "%s: the owner is a candidate" % str(c["id"]))
		var sides := {}
		for d in c["details"]:
			ok(cf.fits(str(d["id"]), owner), "%s: '%s' fits the owner" % [str(c["id"]), str(d["short"])])
			sides[str(d["side"])] = true
		ok(sides.size() == 2, "%s: details on both sides, so turning it over matters" % str(c["id"]))
		var red_herring := false
		for r in cf.candidates():
			if str(r) == owner:
				continue
			var n := 0
			for d in c["details"]:
				if cf.fits(str(d["id"]), str(r)):
					n += 1
			lt(n, 3, "%s: %s does not fit every clue" % [str(c["id"]), str(r)])
			if n > 0:
				red_herring = true
			ok((c["wrong"] as Dictionary).has(str(r)), "%s: a lesson for guessing %s" % [str(c["id"]), str(r)])
		ok(red_herring, "%s: some other candidate fits some clue, so reasoning matters" % str(c["id"]))
		var r := CasePilot.solve(cf)
		ok(bool(r.get("correct", false)), "%s: the reference player solves it" % str(c["id"]))
		eq(int(r.get("stars", 0)), 3, "%s: with three stars and no hints" % str(c["id"]))


# ---- T01 -------------------------------------------------------------------------------------
func test_t01_each_clue_is_discovered_once() -> void:
	var c := _case("c1")
	var flour := "flour"
	ok(c.can_tap(flour), "the flour is on the front, facing us")
	ok(bool(c.discover(flour)["ok"]), "found")
	for i in 5:
		var again := c.discover(flour)
		no(bool(again["ok"]), "tapping it again finds nothing new (%d)" % (i + 1))
		eq(str(again["why"]), "found", "and says it is already in the evidence")
	eq(c.s["found"], ["flour"], "one card for it")
	var found_events := 0
	for e in c.events:
		if str(e["type"]) == "found":
			found_events += 1
	eq(found_events, 1, "one discovery event")
	# a detail on the back cannot be found from the front
	no(c.can_tap("ticket"), "the ticket is on the back")
	no(bool(c.discover("ticket")["ok"]), "so it cannot be tapped yet")
	c.turn(180.0)
	eq(c.side(), "back", "turned over")
	ok(bool(c.discover("ticket")["ok"]), "now it can")
	c.turn(-60.0)
	no(c.can_tap("tag"), "an object turned edge-on cannot be tapped (no accidental taps)")


# ---- T02 -------------------------------------------------------------------------------------
func test_t02_a_wrong_guess_never_soft_locks_a_case() -> void:
	for cd in _db()["cases"]["cases"]:
		var c := _case(str(cd["id"]))
		var owner := str(cd["owner"])
		# find everything, try every card on everyone, then guess every wrong person that can be guessed
		for side in ["front", "back"]:
			CasePilot.face(c, side)
			for id in c.detail_ids():
				if c.can_tap(str(id)):
					c.discover(str(id))
		for id in c.s["found"]:
			for r in c.candidates():
				c.link(str(id), str(r))
		for r in c.candidates():
			if str(r) == owner:
				continue
			for i in 3:
				var w := c.propose(str(r))
				if bool(w["ok"]):
					no(bool(w["correct"]), "%s: %s is not the owner" % [str(cd["id"]), str(r)])
					ok(not str(w["text"]).is_empty(), "%s: the wrong guess teaches something" % str(cd["id"]))
		no(bool(c.s["solved"]), "%s: still unsolved after wrong guesses" % str(cd["id"]))
		ok(c.can_propose(owner), "%s: the owner can still be named" % str(cd["id"]))
		ok(bool(c.propose(owner)["correct"]), "%s: and solving it still works" % str(cd["id"]))


# ---- T03 -------------------------------------------------------------------------------------
func test_t03_naming_the_owner_needs_evidence() -> void:
	for cd in _db()["cases"]["cases"]:
		var c := _case(str(cd["id"]))
		var owner := str(cd["owner"])
		var blind := c.propose(owner)
		no(bool(blind["ok"]), "%s: naming the owner with no evidence is refused" % str(cd["id"]))
		eq(str(blind["why"]), "evidence", "%s: because there is no evidence" % str(cd["id"]))
		no(bool(c.s["solved"]), "%s: a blind guess solves nothing" % str(cd["id"]))
		# one fitting clue is not enough
		for side in ["front", "back"]:
			CasePilot.face(c, side)
			for id in c.detail_ids():
				if c.can_tap(str(id)) and c.s["found"].is_empty():
					c.discover(str(id))
		c.link(str(c.s["found"][0]), owner)
		eq(c.evidence_for(owner).size(), 1, "%s: one clue fits" % str(cd["id"]))
		no(c.can_propose(owner), "%s: one clue is not enough" % str(cd["id"]))
	# a clue tried against someone who does not have its trait is not evidence for them
	var g := _case("c1")
	g.discover("flour")
	g.link("flour", "moss")
	eq(g.evidence_for("moss").size(), 0, "a card that doesn't fit is no evidence")
	no(bool(g.link("tag", "moretti")["ok"]), "a clue not yet found cannot be used")


# ---- T04 -------------------------------------------------------------------------------------
func test_t04_hints_take_nothing_away() -> void:
	for cd in _db()["cases"]["cases"]:
		var c := _case(str(cd["id"]))
		var owner_name := str(c.resident(str(cd["owner"]))["name"])
		var seen_kinds := {}
		var guard := 0
		while not bool(c.s["solved"]) and guard < 30:
			guard += 1
			var before := c.s.duplicate(true)
			var h := c.hint()
			ok(bool(h["ok"]), "%s: a hint is always available" % str(cd["id"]))
			no(str(h["text"]).contains(owner_name) or str(h["text"]).contains(owner_name.split(" ")[0]), "%s: no hint names the owner (%s)" % [str(cd["id"]), str(h["text"])])
			eq(c.s["found"], before["found"], "%s: a hint takes no clue away" % str(cd["id"]))
			eq(c.s["links"], before["links"], "%s: nor any tried card" % str(cd["id"]))
			eq(c.s["wrong"], before["wrong"], "%s: nor any guess" % str(cd["id"]))
			seen_kinds[str(h["kind"])] = true
			# follow the hint, as a player would
			match str(h["kind"]):
				"detail":
					CasePilot.face(c, str(c.detail(str(h["target"]))["side"]))
					c.discover(str(h["target"]))
				"card":
					for r in c.candidates():
						c.link(str(h["target"]), str(r))
				"decide":
					c.propose(str(cd["owner"]))
		ok(bool(c.s["solved"]), "%s: following the hints alone solves the case" % str(cd["id"]))
		ge(c.stars(), int(_db()["tuning"]["stars"]["lowest"]), "%s: never below one star" % str(cd["id"]))
	var c := _case("c1")
	c.hint()
	eq(c.stars(), 3, "the first hint is free")
	c.hint()
	eq(c.stars(), 2, "later ones cost a star (a case can be replayed for three)")


# ---- T05 -------------------------------------------------------------------------------------
func test_t05_an_unsolved_case_comes_back_exactly() -> void:
	var save := (Progress.DEFAULTS["desk"] as Dictionary).duplicate(true)
	var desk := Desk.new(_db(), save)
	var c := desk.open_case("c2")
	c.turn(131.0)
	c.discover("hair")
	c.link("hair", "pemberton")
	c.link("hair", "grey")
	c.hint()
	var snapshot := c.s.duplicate(true)
	# through JSON and back, as the save file does
	var text := JSON.stringify(save)
	var back: Dictionary = JSON.parse_string(text)
	var desk2 := Desk.new(_db(), back)
	var c2 := desk2.open_case("c2")
	eq(float(c2.s["angle"]), 131.0, "turned exactly as it was")
	eq(c2.s["found"], snapshot["found"], "the same clues found")
	eq(c2.s["links"], snapshot["links"], "the same cards tried, with the same results")
	eq(int(c2.s["hints"]), 1, "the same hints asked for")
	eq(c2.side(), "back", "the same side facing")


# ---- the desk -----------------------------------------------------------------------------------
func test_the_desk_progresses_and_pays_once() -> void:
	var desk := _desk()
	eq(desk.next_case(), "c1", "the glove first")
	no(desk.is_open("c2"), "the second case waits")
	var c := desk.open_case("c1")
	CasePilot.solve(c)
	var r := desk.complete(c)
	ok(bool(r["ok"]) and bool(r["first"]), "solved for the first time")
	eq(str(r["decoration"]), "bread_basket", "a decoration for the desk")
	ok(not (r["connection"] as Dictionary).is_empty(), "a connection revealed")
	eq(desk.stars("c1"), 3, "three stars")
	no(bool(desk.complete(c)["ok"]), "completing the same case file again does nothing")
	eq(desk.decorations().size(), 1, "one decoration, not two")
	ok(desk.is_open("c2"), "the next case opens")
	ok((desk.s["known"]["moretti"] as Array).has("flour"), "what the evidence showed about Gus is known")
	# replaying keeps the best
	var again := desk.open_case("c1")
	again.hint()
	again.hint()
	again.hint()
	CasePilot.solve(again)
	var r2 := desk.complete(again)
	ok(bool(r2["ok"]) and not bool(r2["first"]), "a replay counts")
	eq(int(r2["stars"]), 1, "earned one star this time")
	eq(desk.stars("c1"), 3, "but the best is kept")


func test_skins_open_with_stars_and_the_story_ends_with_the_reveal() -> void:
	var desk := _desk()
	var r := desk.set_skin("sage")
	no(bool(r["ok"]), "the sage desk is locked at first")
	ok(str(r["text"]).contains("stars"), "and says how many stars it needs")
	var last: Dictionary = {}
	while not desk.finished():
		var c := desk.open_case(desk.next_case())
		CasePilot.solve(c)
		last = desk.complete(c)
	eq(desk.total_stars(), 24, "every case with three stars")
	ok(bool(desk.set_skin("lamplight")["ok"]), "every desk open")
	eq(desk.connections().size(), 8, "eight connections")
	var c8 := desk.case_def("c8")
	ok(str(c8["reveal"]).contains("Albert"), "the last case reveals who A.G. was")


func test_a_damaged_save_is_repaired() -> void:
	var junk := {"solved": {"c1": 9, "zz": 2, "c2": "x"}, "progress": {"c3": {"angle": "spin", "found": ["label", "label", "ghost", 4], "links": [["label", "chen", false], ["label", "chen", true], ["nope", "chen", true], "x"], "hints": -3, "wrong": ["chen", "kowalski", "kowalski", "nobody"], "solved": true, "extra": 1}, "c9": {}, "c4": "x"},
		"known": {"moss": ["cat", "cat", "violin", 3], "nobody": ["x"]}, "skin": "lamplight", "rogue": 1}
	var d := Desk.new(_db(), junk)
	eq(d.s["solved"], {"c1": 3}, "stars clamped, unknown and broken cases dropped")
	eq((d.s["progress"] as Dictionary).keys(), ["c3"], "only the real case in progress is kept")
	var p: Dictionary = d.s["progress"]["c3"]
	eq(float(p["angle"]), 0.0, "a nonsense angle faces front")
	eq(p["found"], ["label"], "duplicates and unknown details dropped")
	eq(p["links"], [["label", "chen", true]], "one link per pair, with the case's own answer")
	eq(int(p["hints"]), 0, "negative hints become 0")
	eq(p["wrong"], ["kowalski"], "the owner can never be a wrong guess; duplicates dropped")
	no(bool(p["solved"]), "a case with too little evidence cannot be marked solved")
	no(p.has("extra"), "unknown fields dropped")
	eq(d.s["known"], {"moss": ["cat"]}, "only real traits of real people are known")
	eq(str(d.s["skin"]), "oak", "a locked skin falls back to oak")
	no(d.s.has("rogue"), "unknown keys dropped")
	var good := _desk()
	var c := good.open_case("c1")
	c.discover("flour")
	c.link("flour", "moretti")
	var copy := good.s.duplicate(true)
	Desk.new(_db(), copy)
	eq(copy, good.s, "repairing a sound save changes nothing")


# ---- random stress -------------------------------------------------------------------------------------
func test_random_play_never_breaks_a_case() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1414
	for round in 40:
		var cd: Dictionary = _db()["cases"]["cases"][round % 8]
		var c := _case(str(cd["id"]))
		var guard := 0
		while not bool(c.s["solved"]) and guard < 400:
			guard += 1
			match rng.randi_range(0, 5):
				0: c.turn(rng.randf_range(-200.0, 200.0))
				1: c.discover(str(c.detail_ids()[rng.randi_range(0, 2)]))
				2:
					if not c.s["found"].is_empty():
						c.link(str(c.s["found"][rng.randi_range(0, c.s["found"].size() - 1)]), str(c.candidates()[rng.randi_range(0, c.candidates().size() - 1)]))
				3: c.propose(str(c.candidates()[rng.randi_range(0, c.candidates().size() - 1)]))
				4:
					if rng.randf() < 0.2:
						c.hint()
				5: c.link("ghost", "nobody")
			var copy := c.s.duplicate(true)
			CaseFile.new(_db(), cd, copy)
			if copy != c.s:
				fail("round %d: random play left a state that repair would change: %s" % [round, str(c.s)])
				return
		# however it went, the reference player can always finish
		if not bool(c.s["solved"]):
			ok(bool(CasePilot.solve(c).get("correct", false)), "round %d: still solvable after random play" % round)
		ok(bool(c.s["solved"]), "round %d: solved" % round)
