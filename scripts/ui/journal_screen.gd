extends Screen
## The mystery journal: every case solved, with the memory it gave back; the
## residents met, what the evidence has shown about each, and the
## connections between them that the cases revealed.

func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var desk := Progress.desk(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(16.0, 560.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("back", 52.0, "secondary")
	back.name = "BackButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: App.go("home", {}))
	head.add_child(back)
	var title := UI.fit(UI.title("Journal", 30, Pal.COCOA))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var list := UI.vbox(10)
	list.name = "Entries"
	col.add_child(UI.scroll(list))
	list.add_child(_heading("CASES (%d of %d)" % [(desk.s["solved"] as Dictionary).size(), desk.cases().size()]))
	for c in desk.cases():
		var id := str(c["id"])
		if desk.is_solved(id):
			var card := _card(str(c["title"]), str(c["memory"]))
			card.name = "Case%s" % id.to_pascal_case()
			list.add_child(card)
			if c.has("reveal"):
				var rv := _card("A secret on Bramble Lane", str(c["reveal"]))
				rv.name = "RevealCard"
				list.add_child(rv)
	if (desk.s["solved"] as Dictionary).is_empty():
		list.add_child(_card("Nothing yet", "Solve a case and its story is kept here."))
	list.add_child(_heading("RESIDENTS"))
	var traits: Dictionary = GameData.db()["tuning"]["traits"]
	for id in desk.met():
		var r := desk.resident(str(id))
		var known: Array = (desk.s["known"] as Dictionary).get(str(id), [])
		var facts: PackedStringArray = []
		for t in known:
			facts.append(str(traits.get(str(t), t)).trim_suffix("."))
		var text := str(r["role"]) + (". Known: " + ", ".join(facts) + "." if not facts.is_empty() else ". Nothing known yet.")
		var card := _card(str(r["name"]), text, r["look"])
		card.name = "Resident%s" % str(id).to_pascal_case()
		list.add_child(card)
	list.add_child(_heading("CONNECTIONS (%d)" % desk.connections().size()))
	for con in desk.connections():
		var a := desk.resident(str(con["a"]))
		var b := desk.resident(str(con["b"]))
		list.add_child(_card("%s & %s" % [str(a["name"]).split(" ")[0], str(b["name"]).split(" ")[0]], str(con["text"])))


func _heading(text: String) -> Label:
	return UI.label(text, 14, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT)


func _card(title: String, text: String, look: Dictionary = {}) -> PanelContainer:
	var card := UI.card(12.0, Pal.PAPER, false)
	var row := UI.hbox(10)
	card.add_child(row)
	if not look.is_empty():
		var face := Control.new()
		face.custom_minimum_size = Vector2(56, 56)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.draw.connect(func() -> void:
			Draw.rounded_rect(face, Rect2(Vector2.ZERO, face.size), Pal.LINEN_PALE, 12.0)
			Portrait.draw(face, face.size * 0.5, 22.0, look))
		row.add_child(face)
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var t := UI.label(title, 17, Pal.COCOA, true, HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var body := UI.label(text, 15, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(body)
	return card


func on_back() -> bool:
	App.go("home", {})
	return true
