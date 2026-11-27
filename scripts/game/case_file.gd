class_name CaseFile
extends RefCounted
## One case on the counter: the object (turned to show its front or back),
## the details found on it, the clue cards tried against the residents, the
## hints asked for, the wrong guesses. Plain data in, plain data out: `s` is
## the saved state of this case, changed in place, so an unsolved case comes
## back exactly as it was left (blueprint T05). Every action returns
## {"ok", "why", "text", ...}; a refused action changes nothing.

var db: Dictionary
var def: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []

var _details: Dictionary = {}
var _residents: Dictionary = {}


func _init(p_db: Dictionary, case_def: Dictionary, state: Dictionary) -> void:
	db = p_db
	def = case_def
	s = state
	for d in def["details"]:
		_details[str(d["id"])] = d
	for r in db["residents"]["residents"]:
		_residents[str(r["id"])] = r
	repair()
	events.clear()


static func fresh_state(case_id: String) -> Dictionary:
	return {"id": case_id, "angle": 0.0, "found": [], "links": [], "hints": 0, "wrong": [], "solved": false}


# ---- content --------------------------------------------------------------------------------
func detail(id: String) -> Dictionary:
	return _details.get(id, {})


func detail_ids() -> Array:
	var out: Array = []
	for d in def["details"]:
		out.append(str(d["id"]))
	return out


func resident(id: String) -> Dictionary:
	return _residents.get(id, {})


func candidates() -> Array:
	return def["candidates"]


func required() -> int:
	return int(def["required"])


## Does this clue fit this resident? (They have the trait the clue points to.)
func fits(detail_id: String, resident_id: String) -> bool:
	var d := detail(detail_id)
	return not d.is_empty() and (resident(resident_id).get("traits", []) as Array).has(str(d["trait"]))


# ---- the object -------------------------------------------------------------------------------------
## The side facing the player: "front" while the object is turned less than a quarter turn, else "back".
func side() -> String:
	return "front" if absf(wrapf(float(s["angle"]), -180.0, 180.0)) <= 90.0 else "back"


## How squarely the object faces the player (1 = flat on, 0 = edge on).
func facing() -> float:
	return absf(cos(deg_to_rad(float(s["angle"]))))


func turn(degrees: float) -> void:
	var before := side()
	s["angle"] = wrapf(float(s["angle"]) + degrees, -180.0, 180.0)
	if side() != before:
		events.append({"type": "flipped", "side": side()})


## Can this detail be touched now? It must be on the side facing the player, and the object turned enough towards them.
func can_tap(detail_id: String) -> bool:
	var d := detail(detail_id)
	return not d.is_empty() and str(d["side"]) == side() and facing() >= float(db["tuning"]["turn"]["face_threshold"])


func is_found(detail_id: String) -> bool:
	return (s["found"] as Array).has(detail_id)


## Finds a detail: its clue card joins the evidence, once (T01).
func discover(detail_id: String) -> Dictionary:
	var d := detail(detail_id)
	if d.is_empty():
		return _no("unknown", "There is nothing there.")
	if is_found(detail_id):
		return _no("found", "Already in your evidence: %s." % str(d["short"]))
	if not can_tap(detail_id):
		return _no("hidden", "That is on the other side. Turn the object over.")
	(s["found"] as Array).append(detail_id)
	events.append({"type": "found", "detail": detail_id})
	return {"ok": true, "text": str(d["text"])}


# ---- evidence against people --------------------------------------------------------------------------
func link_result(detail_id: String, resident_id: String) -> int:
	for l in s["links"]:
		if str(l[0]) == detail_id and str(l[1]) == resident_id:
			return 1 if bool(l[2]) else 0
	return -1


## Tries a clue card against a resident: it fits, or it doesn't. Trying the same pair again changes nothing.
func link(detail_id: String, resident_id: String) -> Dictionary:
	if not is_found(detail_id):
		return _no("not_found", "Find that clue on the object first.")
	if not candidates().has(resident_id):
		return _no("unknown", "That person isn't in this case.")
	var known := link_result(detail_id, resident_id)
	var f := fits(detail_id, resident_id)
	if known < 0:
		(s["links"] as Array).append([detail_id, resident_id, f])
		events.append({"type": "linked", "detail": detail_id, "resident": resident_id, "fits": f})
	var name := str(resident(resident_id)["name"]).split(" ")[0]
	var trait_text := str(db["tuning"]["traits"].get(str(detail(detail_id)["trait"]), ""))
	return {"ok": true, "fits": f, "new": known < 0,
		"text": ("Fits %s: %s." % [name, trait_text.to_lower()]) if f else ("Doesn't fit %s." % name)}


## The clues found and tried that fit this resident.
func evidence_for(resident_id: String) -> Array:
	var out: Array = []
	for l in s["links"]:
		if str(l[1]) == resident_id and bool(l[2]) and is_found(str(l[0])):
			out.append(str(l[0]))
	return out


## An owner can only be named with evidence: enough fitting clues tried against them (T03).
func can_propose(resident_id: String) -> bool:
	return candidates().has(resident_id) and evidence_for(resident_id).size() >= required()


## Names an owner. Right: the case is solved. Wrong: a targeted lesson, and the case goes on (T02).
func propose(resident_id: String) -> Dictionary:
	if bool(s["solved"]):
		return _no("solved", "This case is already solved.")
	if not candidates().has(resident_id):
		return _no("unknown", "That person isn't in this case.")
	if not can_propose(resident_id):
		var have := evidence_for(resident_id).size()
		return _no("evidence", "You need %d clues that fit %s before you can be sure (you have %d)." % [required(), str(resident(resident_id)["name"]).split(" ")[0], have])
	if resident_id == str(def["owner"]):
		s["solved"] = true
		events.append({"type": "solved", "resident": resident_id, "stars": stars()})
		return {"ok": true, "correct": true, "stars": stars()}
	if not (s["wrong"] as Array).has(resident_id):
		(s["wrong"] as Array).append(resident_id)
	var lesson := str((def["wrong"] as Dictionary).get(resident_id, "Not quite. Look at the object again."))
	events.append({"type": "wrong", "resident": resident_id})
	return {"ok": true, "correct": false, "text": lesson}


# ---- hints -------------------------------------------------------------------------------------------
## The next nudge. Hints never take anything away - no clue, no card, no guess is undone (T04) -
## and never name the owner. Past the free ones, each costs a star (best of three is kept, and a case can be replayed).
func hint() -> Dictionary:
	if bool(s["solved"]):
		return _no("solved", "This case is already solved.")
	s["hints"] = int(s["hints"]) + 1
	var out := {"ok": true, "kind": "", "target": "", "text": ""}
	for id in detail_ids():
		if not is_found(str(id)):
			var d := detail(str(id))
			out["kind"] = "detail"
			out["target"] = str(id)
			out["text"] = "Look closely at the %s of the %s%s." % [str(d["side"]), _object_name(), "" if str(d["side"]) == side() else " - turn it over"]
			events.append({"type": "hint", "kind": "detail", "target": str(id)})
			return out
	var owner := str(def["owner"])
	for id in detail_ids():
		if link_result(str(id), owner) < 0:
			out["kind"] = "card"
			out["target"] = str(id)
			out["text"] = "Try the \"%s\" card on each person in turn." % str(detail(str(id))["short"])
			events.append({"type": "hint", "kind": "card", "target": str(id)})
			return out
	out["kind"] = "decide"
	out["text"] = "You have all the evidence. Who do all of the clues fit?"
	events.append({"type": "hint", "kind": "decide", "target": ""})
	return out


func stars() -> int:
	var t: Dictionary = db["tuning"]["stars"]
	return clampi(int(t["best"]) - maxi(0, int(s["hints"]) - int(t["free_hints"])), int(t["lowest"]), int(t["best"]))


func _object_name() -> String:
	return str(def["title"]).replace("The ", "").to_lower()


# ---- repair -------------------------------------------------------------------------------------------
func repair() -> void:
	s["id"] = str(def["id"])
	s["angle"] = wrapf(_num(s.get("angle"), 0.0), -180.0, 180.0) if typeof(s.get("angle")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	var ids := detail_ids()
	var found: Array = s["found"] if typeof(s.get("found")) == TYPE_ARRAY else []
	var seen := {}
	for f in found.duplicate():
		if typeof(f) != TYPE_STRING or not ids.has(str(f)) or seen.has(str(f)):
			found.erase(f)
		else:
			seen[str(f)] = true
	s["found"] = found
	var links: Array = s["links"] if typeof(s.get("links")) == TYPE_ARRAY else []
	var pairs := {}
	for l in links.duplicate():
		var good := typeof(l) == TYPE_ARRAY and (l as Array).size() == 3 and found.has(str(l[0])) and candidates().has(str(l[1]))
		var key := "%s/%s" % [str(l[0]), str(l[1])] if good else ""
		if not good or pairs.has(key):
			links.erase(l)
			continue
		pairs[key] = true
		var f := fits(str(l[0]), str(l[1]))
		if typeof(l[2]) != TYPE_BOOL or bool(l[2]) != f:
			l[2] = f    # whether a clue fits is a fact of the case, never a saved opinion
	s["links"] = links
	s["hints"] = maxi(0, int(_num(s.get("hints"), 0.0)))
	var wrong: Array = s["wrong"] if typeof(s.get("wrong")) == TYPE_ARRAY else []
	for w in wrong.duplicate():
		if typeof(w) != TYPE_STRING or not candidates().has(str(w)) or str(w) == str(def["owner"]) or wrong.count(w) > 1:
			wrong.erase(w)
	s["wrong"] = wrong
	s["solved"] = typeof(s.get("solved")) == TYPE_BOOL and bool(s["solved"]) and evidence_for(str(def["owner"])).size() >= required()
	for k in s.keys():
		if not ["id", "angle", "found", "links", "hints", "wrong", "solved"].has(k):
			s.erase(k)


static func _num(v: Variant, fallback: float) -> float:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return float(v) if is_finite(float(v)) else fallback
	return fallback


func _no(why: String, text: String) -> Dictionary:
	return {"ok": false, "why": why, "text": text}
