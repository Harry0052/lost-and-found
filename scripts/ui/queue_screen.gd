extends Screen
## The case queue: every parcel on the shelf - the ones solved (with their
## stars), the one half solved, the next one, and the ones still wrapped.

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
	var title := UI.fit(UI.title("The shelf", 30, Pal.COCOA))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var list := UI.vbox(8)
	list.name = "Cases"
	col.add_child(UI.scroll(list))
	for i in desk.cases().size():
		var c: Dictionary = desk.cases()[i]
		var id := str(c["id"])
		var open := desk.is_open(id)
		var solved := desk.is_solved(id)
		var text := ""
		if solved:
			text = "%s - %d of 3 stars" % [str(c["title"]), desk.stars(id)]
		elif desk.in_progress(id):
			text = "%s - %d of 3 clues found" % [str(c["title"]), (Save.data["desk"]["progress"][id]["found"] as Array).size()]
		elif open:
			text = "%s - new" % str(c["title"])
		else:
			text = "Case %d - still wrapped" % (i + 1)
		var b := UI.button(text, "primary" if open and not solved else "secondary", "check" if solved else ("play" if open else "lock"))
		b.name = "Case%dButton" % (i + 1)
		b.clip_text = true
		b.custom_minimum_size.y = 60
		b.pressed.connect(func() -> void:
			if not open:
				App.toast("Solve the case before it to unwrap this one.")
				Audio.play("nope")
				return
			App.go("case", {"case": id}))
		list.add_child(b)
	var note := UI.label("Solved cases can be opened again for more stars; the best is kept.", 14, Pal.INK_SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(note)


func on_back() -> bool:
	App.go("home", {})
	return true
