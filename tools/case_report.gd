extends SceneTree
## Content report: every case checked as a puzzle. For each: the owner fits
## every clue; some other candidate fits some clue (so reasoning matters); no
## other candidate fits them all; the reference player solves it with three
## stars; a player who only follows hints solves it too; and nobody can be
## named without evidence.
##   godot --headless --path . --script res://tools/case_report.gd
## Writes docs/case_report.txt.

var _out: PackedStringArray = []


func _initialize() -> void:
	GameData.load_all()
	var db := GameData.db()
	var ok := true
	_say("Lost & Found content report: each case as a puzzle.")
	_say("")
	var desk := Desk.new(db, (Progress.DEFAULTS["desk"] as Dictionary).duplicate(true))
	for cd in desk.cases():
		var c := CaseFile.new(db, cd, CaseFile.fresh_state(str(cd["id"])))
		var owner := str(cd["owner"])
		var fit_owner := 0
		var herrings: PackedStringArray = []
		var unique := true
		for d in cd["details"]:
			if c.fits(str(d["id"]), owner):
				fit_owner += 1
		for r in c.candidates():
			if str(r) == owner:
				continue
			var n := 0
			for d in cd["details"]:
				if c.fits(str(d["id"]), str(r)):
					n += 1
			if n > 0:
				herrings.append("%s fits %d" % [str(c.resident(str(r))["name"]).split(" ")[0], n])
			if n >= (cd["details"] as Array).size():
				unique = false
		var blind := not bool(c.propose(owner)["ok"])
		var solved := CasePilot.solve(CaseFile.new(db, cd, CaseFile.fresh_state(str(cd["id"]))))
		var hinted := CaseFile.new(db, cd, CaseFile.fresh_state(str(cd["id"])))
		var hints := 0
		while not bool(hinted.s["solved"]) and hints < 20:
			var h := hinted.hint()
			hints += 1
			match str(h["kind"]):
				"detail":
					CasePilot.face(hinted, str(hinted.detail(str(h["target"]))["side"]))
					hinted.discover(str(h["target"]))
				"card":
					for r in hinted.candidates():
						hinted.link(str(h["target"]), str(r))
				"decide":
					for r in hinted.candidates():
						if hinted.evidence_for(str(r)).size() == (cd["details"] as Array).size():
							hinted.propose(str(r))
		var good := fit_owner == (cd["details"] as Array).size() and not herrings.is_empty() and unique and blind and bool(solved.get("correct", false)) and int(solved.get("stars", 0)) == 3 and bool(hinted.s["solved"])
		if not good:
			ok = false
		_say("  %-22s %s  owner fits %d/3; red herrings: %s; blind guess refused: %s; reference player: %d stars; hints only: solved in %d hints" % [str(cd["title"]), "OK  " if good else "FAIL", fit_owner, ", ".join(herrings) if not herrings.is_empty() else "none", "yes" if blind else "NO", int(solved.get("stars", 0)), hints])
	_say("")
	_say("RESULT: %s" % ("every case is a fair puzzle: solvable with evidence, never by a blind guess" if ok else "a case needs work"))
	var f := FileAccess.open("res://docs/case_report.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	quit(0 if ok else 1)


func _say(line: String) -> void:
	_out.append(line)
	print(line)
