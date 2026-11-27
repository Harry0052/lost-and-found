class_name Desk
extends RefCounted
## The lost-and-found counter between cases: which cases are solved and how
## many stars each earned (the best is kept), the cases still in progress
## (each kept exactly as it was left), the decorations and desk skins earned,
## what is known about each resident, and the connections between them.

var db: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_db: Dictionary, state: Dictionary) -> void:
	db = p_db
	s = state
	repair()
	events.clear()


# ---- content -------------------------------------------------------------------------------------
func cases() -> Array:
	return db["cases"]["cases"]


func case_def(id: String) -> Dictionary:
	for c in cases():
		if str(c["id"]) == id:
			return c
	return {}


func case_index(id: String) -> int:
	for i in cases().size():
		if str(cases()[i]["id"]) == id:
			return i
	return -1


func residents() -> Array:
	return db["residents"]["residents"]


func resident(id: String) -> Dictionary:
	for r in residents():
		if str(r["id"]) == id:
			return r
	return {}


# ---- state -----------------------------------------------------------------------------------------
func is_solved(id: String) -> bool:
	return (s["solved"] as Dictionary).has(id)


func stars(id: String) -> int:
	return int((s["solved"] as Dictionary).get(id, 0))


func total_stars() -> int:
	var n := 0
	for k in s["solved"]:
		n += int(s["solved"][k])
	return n


## A case is open once the one before it is solved; the first is always open.
func is_open(id: String) -> bool:
	var i := case_index(id)
	return i == 0 or (i > 0 and is_solved(str(cases()[i - 1]["id"])))


## The case to offer next: the first unsolved open one ("" when every case is solved).
func next_case() -> String:
	for c in cases():
		if not is_solved(str(c["id"])) and is_open(str(c["id"])):
			return str(c["id"])
	return ""


func in_progress(id: String) -> bool:
	return (s["progress"] as Dictionary).has(id)


## The case to work on, exactly as it was left (a fresh one if it was never started or was solved).
func open_case(id: String) -> CaseFile:
	var prog: Dictionary = s["progress"]
	if not prog.has(id):
		prog[id] = CaseFile.fresh_state(id)
	return CaseFile.new(db, case_def(id), prog[id])


## Called when a case is solved: the stars (best kept), and on the first solve the decoration,
## the connection, and what was learned about the owner. Pays once per case solve.
func complete(c: CaseFile) -> Dictionary:
	var id := str(c.def["id"])
	var out := {"ok": false, "first": false, "stars": 0, "best": 0, "decoration": "", "connection": {}, "skins": []}
	if not bool(c.s["solved"]):
		return out
	if not (s["progress"] as Dictionary).has(id):
		return out    # already completed: this case file is spent
	out["ok"] = true
	var st := c.stars()
	var skins_before := unlocked_skins()
	out["first"] = not is_solved(id)
	out["stars"] = st
	s["solved"][id] = maxi(stars(id), st)
	out["best"] = stars(id)
	(s["progress"] as Dictionary).erase(id)
	if bool(out["first"]):
		out["decoration"] = str(c.def.get("decoration", ""))
		var con: Dictionary = db["residents"]["connections"].get(id, {})
		out["connection"] = con
	# what the evidence showed about each person it fitted
	for l in c.s["links"]:
		if bool(l[2]):
			learn(str(l[1]), str(c.detail(str(l[0]))["trait"]))
	for sk in unlocked_skins():
		if not skins_before.has(sk):
			(out["skins"] as Array).append(sk)
	events.append({"type": "complete", "case": id, "stars": st})
	return out


func learn(resident_id: String, trait_id: String) -> void:
	var known: Dictionary = s["known"]
	if not known.has(resident_id):
		known[resident_id] = []
	if not (known[resident_id] as Array).has(trait_id):
		(known[resident_id] as Array).append(trait_id)


func decorations() -> Array:
	var out: Array = []
	for c in cases():
		if is_solved(str(c["id"])) and c.has("decoration"):
			out.append(str(c["decoration"]))
	return out


func connections() -> Array:
	var out: Array = []
	var all: Dictionary = db["residents"]["connections"]
	for c in cases():
		var id := str(c["id"])
		if is_solved(id) and all.has(id):
			out.append(all[id])
	return out


func unlocked_skins() -> Array:
	var out: Array = []
	for sk in db["tuning"]["skins"]:
		if total_stars() >= int(sk["stars"]):
			out.append(str(sk["id"]))
	return out


func set_skin(id: String) -> Dictionary:
	if not unlocked_skins().has(id):
		for sk in db["tuning"]["skins"]:
			if str(sk["id"]) == id:
				return {"ok": false, "why": "locked", "text": "%s opens at %d stars. You have %d." % [str(sk["name"]), int(sk["stars"]), total_stars()]}
		return {"ok": false, "why": "unknown", "text": "There is no such desk."}
	s["skin"] = id
	events.append({"type": "skin", "skin": id})
	return {"ok": true}


## Residents the player has met: the candidates of every open case.
func met() -> Array:
	var out: Array = []
	for c in cases():
		if is_open(str(c["id"])):
			for r in c["candidates"]:
				if not out.has(str(r)):
					out.append(str(r))
	return out


func finished() -> bool:
	return next_case().is_empty()


# ---- repair ------------------------------------------------------------------------------------------
func repair() -> void:
	s["started"] = true
	var ids: Array = []
	for c in cases():
		ids.append(str(c["id"]))
	var solved: Dictionary = s["solved"] if typeof(s.get("solved")) == TYPE_DICTIONARY else {}
	for k in solved.keys():
		var v := clampi(int(CaseFile._num(solved[k], 0.0)), int(db["tuning"]["stars"]["lowest"]), int(db["tuning"]["stars"]["best"]))
		if not ids.has(str(k)) or typeof(solved[k]) not in [TYPE_INT, TYPE_FLOAT]:
			solved.erase(k)
		elif typeof(solved[k]) != TYPE_INT or int(solved[k]) != v:
			solved[k] = v
	s["solved"] = solved
	var prog: Dictionary = s["progress"] if typeof(s.get("progress")) == TYPE_DICTIONARY else {}
	for k in prog.keys():
		if not ids.has(str(k)) or typeof(prog[k]) != TYPE_DICTIONARY:
			prog.erase(k)
		else:
			CaseFile.new(db, case_def(str(k)), prog[k])    # repairs that case's state in place
			if bool(prog[k]["solved"]):
				prog.erase(k)    # a solved case is either completed or played again from fresh
	s["progress"] = prog
	var rids: Array = []
	for r in residents():
		rids.append(str(r["id"]))
	var known: Dictionary = s["known"] if typeof(s.get("known")) == TYPE_DICTIONARY else {}
	for k in known.keys():
		if not rids.has(str(k)) or typeof(known[k]) != TYPE_ARRAY:
			known.erase(k)
			continue
		var traits: Array = (resident(str(k))["traits"] as Array)
		var list: Array = known[k]
		for t in list.duplicate():
			if typeof(t) != TYPE_STRING or not traits.has(str(t)) or list.count(t) > 1:
				list.erase(t)
	s["known"] = known
	if typeof(s.get("skin")) != TYPE_STRING or not unlocked_skins().has(str(s["skin"])):
		s["skin"] = "oak"
	for k in s.keys():
		if not ["started", "solved", "progress", "known", "skin"].has(k):
			s.erase(k)
