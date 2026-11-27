extends Screen
## Home: the lost-and-found counter. The title, one big PLAY / CONTINUE
## button, how many cases are solved, and the way to the journal and the
## choice of desk. Every decoration earned sits on the desk.

var _desk: Desk
var _art: Control


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	_desk = Progress.desk(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_art = Control.new()
	_art.name = "DeskArt"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(func() -> void:
		DeskArt.desk(_art, Rect2(Vector2.ZERO, _art.size), str(_desk.s["skin"]), _desk.decorations(), 0.0))
	add_child(_art)

	var safe := UI.safe_area(20.0, 520.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var badge := UI.badge("%d of %d cases - %d stars" % [(_desk.s["solved"] as Dictionary).size(), _desk.cases().size(), _desk.total_stars()], Pal.PAPER, Pal.INK, 15)
	badge.name = "ProgressBadge"
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badge)
	top.add_child(UI.spacer(true))
	var settings := UI.icon_button("gear", 52.0, "secondary")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: Panels.open_settings())
	top.add_child(settings)
	var logo := UI.vbox(0)
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	var t1 := UI.fit(UI.title("LOST", 60.0 / UI.text_scale, Pal.COCOA))
	logo.add_child(UI.snug(t1, 0.8))
	var t2 := UI.fit(UI.title("& FOUND", 46.0 / UI.text_scale, Pal.SAGE_DEEP))
	logo.add_child(UI.snug(t2, 0.8))
	var tag := UI.label("Every lost thing has someone missing it.", 16, Pal.INK, true)
	tag.name = "Tagline"
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tag)
	col.add_child(UI.spacer(true))
	var next := UI.card(10.0, Pal.PAPER, false)
	next.name = "NextCard"
	var line := UI.label(_progress_line(), 15, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	line.name = "ProgressLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next.add_child(line)
	col.add_child(next)
	var row := UI.hbox(8)
	col.add_child(row)
	var journal := UI.button("Journal", "secondary", "book")
	journal.name = "JournalButton"
	journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal.pressed.connect(func() -> void: App.go("journal", {}))
	row.add_child(journal)
	var skin := UI.button("Desk", "secondary", "star")
	skin.name = "DeskButton"
	skin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin.pressed.connect(_choose_desk)
	row.add_child(skin)
	var play := UI.button("CONTINUE" if Progress.has_played(Save.data) else "PLAY", "primary", "play")
	play.name = "PlayButton"
	play.custom_minimum_size.y = 68
	play.pressed.connect(func() -> void: App.go("queue", {}))
	col.add_child(play)
	Fx.rise_in(play, 0.05)


func _progress_line() -> String:
	if not Progress.has_played(Save.data):
		return "Your first day at the Bramble Lane lost-and-found. Something's already waiting on the counter."
	if _desk.finished():
		return "Every case is solved. Bramble Lane is a little warmer for it."
	var nd := _desk.case_def(_desk.next_case())
	return "On the counter: %s." % str(nd["title"]).to_lower().capitalize() if not _desk.in_progress(str(nd["id"])) else "Still on the counter: %s, half solved." % str(nd["title"])


func _choose_desk() -> void:
	var m := KitModal.new("Choose a desk", true, 360.0)
	m.name = "DeskModal"
	for sk in GameData.db()["tuning"]["skins"]:
		var id := str(sk["id"])
		var open := _desk.unlocked_skins().has(id)
		var b := m.add_button(str(sk["name"]) if open else "%s - %d stars" % [str(sk["name"]), int(sk["stars"])], "primary" if str(_desk.s["skin"]) == id else "secondary", "skin_" + id)
		b.name = "Skin%sButton" % id.to_pascal_case()
	m.closed.connect(func(result: String) -> void:
		if result.begins_with("skin_"):
			var r := _desk.set_skin(result.substr(5))
			if not bool(r["ok"]):
				App.toast(str(r["text"]))
				Audio.play("nope")
			else:
				Audio.play("tap")
				Save.flush()
				_art.queue_redraw())
	App.push_modal(m)


func _process(_delta: float) -> void:
	var tag := find_child("Tagline", true, false) as Control
	var next := find_child("NextCard", true, false) as Control
	if tag == null or next == null:
		return
	var top := tag.get_global_rect().end.y + 10.0
	var bottom := next.get_global_rect().position.y - 10.0
	var w := minf(App.viewport_size().x - 32.0, 480.0)
	_art.position = Vector2((App.viewport_size().x - w) * 0.5, top)
	_art.size = Vector2(w, maxf(80.0, bottom - top))


func on_back() -> bool:
	return false
