class_name Progress
extends RefCounted
## SaveV1: what Lost & Found keeps between sessions - the cases solved and
## their stars, every unsolved case exactly as it was left (turned this way,
## these clues found, these cards tried - blueprint T05), what is known about
## each resident, and the desk chosen.

const SAVE_VERSION := 1

const DEFAULTS := {
	"settings": {},
	"desk": {"started": false, "solved": {}, "progress": {}, "known": {}, "skin": "oak"},
}


static func sanitize(d: Dictionary) -> void:
	if typeof(d.get("desk")) != TYPE_DICTIONARY:
		d["desk"] = (DEFAULTS["desk"] as Dictionary).duplicate(true)
	var desk := Desk.new(GameData.db(), d["desk"])
	if typeof(d.get("unlocked_content_ids")) == TYPE_ARRAY:
		for id in desk.s["solved"]:
			if not (d["unlocked_content_ids"] as Array).has(id):
				(d["unlocked_content_ids"] as Array).append(id)


static func desk(d: Dictionary) -> Desk:
	return Desk.new(GameData.db(), d["desk"])


static func has_played(d: Dictionary) -> bool:
	return not (d["desk"]["solved"] as Dictionary).is_empty() or not (d["desk"]["progress"] as Dictionary).is_empty() or bool(d.get("tutorial_complete", false))
