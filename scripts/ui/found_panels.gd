class_name FoundPanels
extends RefCounted
## The reunion: the owner with their thing, the memory it brings back, the
## stars, and what the desk gained - all from what really happened.


class Vignette extends Control:
	var look: Dictionary
	var kind: String
	var _t: float = 0.0

	func _init(p_look: Dictionary, p_kind: String) -> void:
		look = p_look
		kind = p_kind
		custom_minimum_size = Vector2(0, 150)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		if not App.reduced_motion():
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Draw.rounded_rect(self, r, Pal.LINEN_PALE, 14.0)
		# a warm glow: the memory
		var glow := 0.35 + (0.0 if App.reduced_motion() else 0.08 * sin(_t * 1.5))
		Draw.glow(self, r.get_center(), r.size.x * 0.45, Color(1.0, 0.85, 0.55, glow), 16)
		Portrait.draw(self, Vector2(r.size.x * 0.38, r.size.y * 0.45), r.size.y * 0.36, look, "happy")
		ObjectArt.draw(self, kind, "front", Vector2(r.size.x * 0.7, r.size.y * 0.58), Vector2(r.size.y * 0.24, r.size.y * 0.24), 1.0)


static func reunion(desk: Desk, c: CaseFile, done: Dictionary) -> KitModal:
	var owner := c.resident(str(c.def["owner"]))
	var m := KitModal.new("Returned to %s" % str(owner["name"]).split(" ")[0], false, 400.0)
	m.name = "ReunionModal"
	m.add(Vignette.new(owner["look"], str(c.def["object"])))
	var mem := UI.label(str(c.def["memory"]), 17, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	mem.name = "MemoryText"
	mem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if UI.font_display != null:
		mem.add_theme_font_override("font", UI.font_display)
	m.add(mem)
	var st := int(done.get("stars", c.stars()))
	var stars := Control.new()
	stars.name = "Stars"
	stars.custom_minimum_size = Vector2(0, 34)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.draw.connect(func() -> void:
		for i in 3:
			var p := Vector2(stars.size.x * 0.5 + (float(i) - 1.0) * 36.0, 17.0)
			if i < st:
				Draw.star(stars, p, 14.0, Pal.GOLD)
			else:
				Draw.star(stars, p, 14.0, Pal.LINEN_DEEP))
	m.add(stars)
	var why := "No hints beyond the first - three stars." if st == 3 else "%d hints asked for. Play it again any time for three stars (the best is kept)." % int(c.s["hints"])
	var wl := UI.label(why, 14, Pal.INK_SOFT)
	wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add(wl)
	if not str(done.get("decoration", "")).is_empty():
		var dl := UI.label("New on your desk: %s." % str(GameData.db()["tuning"]["decorations"].get(str(done["decoration"]), "")), 15, Pal.SAGE_DEEP, true)
		dl.name = "NewDecoration"
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m.add(dl)
	var con: Dictionary = done.get("connection", {})
	if not con.is_empty():
		var cl := UI.label("In the journal: %s" % str(con["text"]), 14, Pal.INK, false)
		cl.name = "NewConnection"
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m.add(cl)
	if c.def.has("reveal") and bool(done.get("first", false)):
		var rv := UI.label(str(c.def["reveal"]), 15, Pal.COCOA, true)
		rv.name = "Reveal"
		rv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m.add(rv)
	for sk in done.get("skins", []):
		for s in GameData.db()["tuning"]["skins"]:
			if str(s["id"]) == str(sk):
				var sl := UI.label("New desk unlocked: %s." % str(s["name"]), 14, Pal.SAGE_DEEP, true)
				m.add(sl)
	m.add_button("Next case" if not desk.next_case().is_empty() else "Read the journal", "primary", "next", Callable(), "play")
	m.add_button("Journal", "secondary", "journal", Callable(), "book")
	m.add_button("Back to the desk", "ghost", "desk", Callable(), "home")
	return m
