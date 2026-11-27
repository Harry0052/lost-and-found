extends Screen
## The counter: Lost & Found's case screen. Drag the object sideways to turn
## it over; tap a ringed detail to note it as a clue; drag a clue card onto a
## person (or tap the card, then the person) to see whether it fits them; when
## enough clues fit someone, Return it to them. Hints nudge without taking
## anything away. Everything is saved as it happens, so a case comes back
## exactly as it was left.

const DRAG_START := 10.0
const TAP_SLOP := 16.0

var desk: Desk
var case_file: CaseFile
## The rules again, under the name the shared soak bot looks for.
var sim: Variant
var view: CaseView
var cards: Array[ClueCard] = []
var people: Dictionary = {}
var case_id: String = ""
var last_complete: Dictionary = {}

var _coach: Coach
var _burst: Burst
var _note: Label
var _title: Label
var _cards_row: HBoxContainer
var _ghost: ClueCard
var _press: Dictionary = {}
var _selected: String = ""
var _snap_to: float = INF
var _leaving: bool = false
var _solved_shown: bool = false
var _tut_turned: bool = false


func _enter() -> void:
	desk = Progress.desk(Save.data)
	case_id = str(screen_args.get("case", desk.next_case()))
	if case_id.is_empty() or not desk.is_open(case_id):
		case_id = "c1"
	case_file = desk.open_case(case_id)
	sim = case_file
	Save.commit()
	var bg := ColorRect.new()
	bg.color = Pal.CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	# header
	var head := UI.hbox(8)
	col.add_child(head)
	var back := UI.icon_button("back", 52.0, "secondary")
	back.name = "BackButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: leave_to("queue"))
	head.add_child(back)
	_title = UI.fit(UI.label(str(case_file.def["title"]), 22, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT), 15)
	_title.name = "CaseTitle"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var hint := UI.button("Hint", "secondary", "bulb")
	hint.name = "HintButton"
	hint.custom_minimum_size = Vector2(104, 52)
	hint.pressed.connect(_on_hint)
	head.add_child(hint)
	# the note: what was just found or learned
	var note_card := UI.card(10.0, Pal.LINEN_PALE, false)
	note_card.name = "NoteCard"
	note_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(note_card)
	_note = UI.label(str(case_file.def["found"]), 15, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	_note.name = "NoteLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.y = UI.fs(15) * 2.6
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note_card.add_child(_note)
	# the object on the table, with a turn-over button for one-tap turning
	var stage := Control.new()
	stage.name = "Stage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 220)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stage)
	view = CaseView.new()
	view.name = "CaseView"
	view.case_file = case_file
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(view)
	var turn := UI.button("Turn", "secondary", "undo")
	turn.name = "TurnButton"
	turn.custom_minimum_size = Vector2(0, 48)
	turn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	turn.position = Vector2(-150, 16)
	turn.pressed.connect(func() -> void: _turn_over())
	stage.add_child(turn)
	stage.resized.connect(func() -> void:
		turn.reset_size()
		turn.position = Vector2(stage.size.x - turn.size.x - 18.0, 18.0))
	# evidence
	var ev_head := UI.label("EVIDENCE - drag a clue onto a person", 13, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT)
	ev_head.name = "EvidenceHeading"
	col.add_child(ev_head)
	_cards_row = UI.hbox(8)
	_cards_row.name = "EvidenceRow"
	col.add_child(_cards_row)
	_build_cards()
	# people
	var people_head := UI.label("WHOSE IS IT?", 13, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT)
	col.add_child(people_head)
	var prow := UI.hbox(8)
	prow.name = "People"
	col.add_child(prow)
	for r in case_file.candidates():
		var rc := ResidentCard.new(case_file, str(r))
		rc.picked.connect(_on_pick)
		rc.returned.connect(_on_return)
		prow.add_child(rc)
		people[str(r)] = rc
	_burst = Burst.new()
	add_child(_burst)
	_ghost = ClueCard.new("drag", "")
	_ghost.name = "DragGhost"
	_ghost.visible = false
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.z_index = 20
	add_child(_ghost)
	_coach = Coach.new()
	_coach.max_width = 260.0
	_coach.font_size = 16.0
	add_child(_coach)
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) and case_id == "c1" else "PLAYING")
	Audio.play_music("theme")
	_refresh()


func _build_cards() -> void:
	# out of the row at once (not just queued), so the new cards keep their names
	for child in _cards_row.get_children():
		_cards_row.remove_child(child)
		child.queue_free()
	cards.clear()
	for i in case_file.detail_ids().size():
		var card: ClueCard
		if i < (case_file.s["found"] as Array).size():
			var id := str(case_file.s["found"][i])
			card = ClueCard.new(id, str(case_file.detail(id)["short"]))
			card.name = "Clue%sCard" % id.to_pascal_case()
			card.pressed.connect(func() -> void: _select(id))
		else:
			card = ClueCard.new()
			card.name = "EmptySlot%d" % i
		_cards_row.add_child(card)
		cards.append(card)


func _refresh() -> void:
	for id in people:
		(people[id] as ResidentCard).refresh()
	for c in cards:
		c.selected = c.detail_id == _selected and not _selected.is_empty()
		c.queue_redraw()


# ---- every frame --------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _leaving:
		return
	view.calm = App.reduced_motion()
	# a released turn settles to face front or back squarely
	if _snap_to != INF and _press.is_empty():
		var a := float(case_file.s["angle"])
		var diff := wrapf(_snap_to - a, -180.0, 180.0)
		var step := diff if App.reduced_motion() else diff * minf(1.0, delta * 12.0)
		if absf(diff) < 0.6:
			step = diff
			_snap_to = INF
		case_file.turn(step)
	for e in case_file.events:
		_on_event(e)
	case_file.events.clear()
	_update_tutorial()


func _on_event(e: Dictionary) -> void:
	match str(e["type"]):
		"flipped":
			Audio.play("flip")
			if App.state == "TUTORIAL":
				_tut_turned = true
		"found":
			Audio.play("found")
			App.haptic(12)
			var p := view.get_global_rect().position + view.detail_point(str(e["detail"]))
			if not App.reduced_motion():
				_burst.sparkle(p, Pal.GOLD, 10)
			_build_cards()
			_after_change()
		"linked":
			Audio.play("fits" if bool(e["fits"]) else "nope_soft")
			App.haptic(15 if bool(e["fits"]) else 8)
			var rc: ResidentCard = people[str(e["resident"])]
			Fx.punch(rc, 0.06, 0.2)
			_after_change()
		"wrong":
			Audio.play("wrong")
			App.haptic(25)
			var rc: ResidentCard = people[str(e["resident"])]
			rc.set_mood("calm")
			_after_change()
		"hint":
			Audio.play("hint")
			_after_change()
		"solved":
			_after_change()


func _after_change() -> void:
	_refresh()
	Save.commit()


func say(text: String) -> void:
	_note.text = text
	Fx.punch(_note.get_parent() as Control, 0.04, 0.18)


# ---- touches --------------------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if _leaving or App.state == "PAUSED" or App.modal_count() > 0 or bool(case_file.s["solved"]):
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _press.is_empty():
			var card := _card_at(touch.position)
			if card != null:
				_press = {"index": touch.index, "from": touch.position, "kind": "card", "detail": card.detail_id, "dragging": false}
			elif view.get_global_rect().has_point(touch.position) and not _over_button(touch.position):
				_press = {"index": touch.index, "from": touch.position, "kind": "object", "angle0": float(case_file.s["angle"]), "dragging": false}
				_snap_to = INF
		elif not touch.pressed and not _press.is_empty() and touch.index == int(_press["index"]):
			var press := _press
			_press = {}
			if str(press["kind"]) == "card":
				_ghost.visible = false
				_clear_drop()
				if bool(press["dragging"]):
					var who := _person_at(touch.position)
					if not who.is_empty():
						_link(str(press["detail"]), who)
					else:
						Audio.play("back")
					# (the release goes on to the card's button so it lets go of the finger; a drag is not a press)
			else:
				if bool(press["dragging"]):
					_snap_to = 0.0 if case_file.side() == "front" else 180.0
				elif touch.position.distance_to(press["from"]) <= TAP_SLOP:
					_tap_object(touch.position - view.get_global_rect().position)
					get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and not _press.is_empty():
		var drag := event as InputEventScreenDrag
		if drag.index != int(_press["index"]):
			return
		var from: Vector2 = _press["from"]
		if not bool(_press["dragging"]) and drag.position.distance_to(from) > DRAG_START:
			_press["dragging"] = true
			if str(_press["kind"]) == "card":
				_ghost.detail_id = str(_press["detail"])
				_ghost.short_text = str(case_file.detail(str(_press["detail"]))["short"])
				_ghost.size = Vector2(110, 84)
				_ghost.visible = true
				Audio.play("pick")
		if bool(_press["dragging"]):
			if str(_press["kind"]) == "card":
				_ghost.position = drag.position - Vector2(55, 100)
				_ghost.queue_redraw()
				var who := _person_at(drag.position)
				for id in people:
					var hot := str(id) == who
					if (people[id] as ResidentCard).drop_hot != hot:
						(people[id] as ResidentCard).drop_hot = hot
						(people[id] as ResidentCard).refresh()
				get_viewport().set_input_as_handled()
			else:
				var a0 := float(_press["angle0"])
				var want := a0 + (drag.position.x - from.x) * float(GameData.db()["tuning"]["turn"]["degrees_per_point"])
				case_file.turn(wrapf(want - float(case_file.s["angle"]), -180.0, 180.0))
				get_viewport().set_input_as_handled()


func _over_button(p: Vector2) -> bool:
	var b := find_child("TurnButton", true, false) as Control
	return b != null and b.get_global_rect().grow(4.0).has_point(p)


func _card_at(p: Vector2) -> ClueCard:
	for c in cards:
		if not c.detail_id.is_empty() and c.get_global_rect().has_point(p):
			return c
	return null


func _person_at(p: Vector2) -> String:
	for id in people:
		if (people[id] as ResidentCard).get_global_rect().grow(6.0).has_point(p):
			return str(id)
	return ""


func _clear_drop() -> void:
	for id in people:
		if (people[id] as ResidentCard).drop_hot:
			(people[id] as ResidentCard).drop_hot = false
			(people[id] as ResidentCard).refresh()


func _tap_object(local: Vector2) -> void:
	var id := view.detail_at(local)
	if id.is_empty():
		# a tap on the object, not on a detail: a gentle word, nothing found (no accidental clues)
		if case_file.facing() < float(GameData.db()["tuning"]["turn"]["face_threshold"]):
			say("Turn it to face you to look closely.")
		return
	var r := case_file.discover(id)
	if bool(r["ok"]):
		say(str(r["text"]))
		view.highlight = ""
	else:
		say(str(r["text"]))


func _turn_over() -> void:
	_snap_to = 180.0 if case_file.side() == "front" else 0.0
	Audio.play("tap")


func _select(id: String) -> void:
	_selected = "" if _selected == id else id
	if not _selected.is_empty():
		say("%s Now tap a person to try it on them." % str(case_file.detail(id)["text"]))
	_refresh()


func _on_pick(resident_id: String) -> void:
	if _selected.is_empty():
		var r := case_file.resident(resident_id)
		say("%s - %s." % [str(r["name"]), str(r["role"])])
		return
	_link(_selected, resident_id)


func _link(detail_id: String, resident_id: String) -> void:
	var r := case_file.link(detail_id, resident_id)
	say(str(r["text"]))
	if not bool(r["ok"]):
		Audio.play("nope")


func _on_return(resident_id: String) -> void:
	var r := case_file.propose(resident_id)
	if not bool(r["ok"]):
		say(str(r["text"]))
		Audio.play("nope")
		return
	if bool(r["correct"]):
		_solved()
	else:
		say(str(r["text"]))


func _on_hint() -> void:
	if bool(case_file.s["solved"]):
		return
	var h := case_file.hint()
	say(str(h["text"]))
	view.highlight = str(h["target"]) if str(h["kind"]) == "detail" else ""
	for c in cards:
		c.hinted = str(h["kind"]) == "card" and c.detail_id == str(h["target"])
		c.queue_redraw()


# ---- the reunion --------------------------------------------------------------------------------------
func _solved() -> void:
	if _solved_shown:
		return
	_solved_shown = true
	_press = {}
	_ghost.visible = false
	last_complete = desk.complete(case_file)
	desk.events.clear()
	if App.state == "TUTORIAL":
		_finish_tutorial()
	Save.flush()
	Audio.play("reunion")
	App.haptic(40)
	(people[str(case_file.def["owner"])] as ResidentCard).set_mood("happy")
	if not App.reduced_motion():
		_burst.confetti(Vector2(App.viewport_size().x * 0.5, App.viewport_size().y * 0.4), [Pal.SAGE, Pal.GOLD, Pal.ROSE, Pal.LINEN], 50)
	var m := FoundPanels.reunion(desk, case_file, last_complete)
	m.closed.connect(func(result: String) -> void:
		if result == "next":
			var nxt := desk.next_case()
			if nxt.is_empty():
				leave_to("journal")
			else:
				_leaving = true
				App.go("case", {"case": nxt})
		elif result == "journal":
			leave_to("journal")
		else:
			leave_to("home"))
	App.push_modal(m)


# ---- the guide: three touches on the first case ----------------------------------------------------
func _update_tutorial() -> void:
	if App.state != "TUTORIAL" or App.modal_count() > 0:
		_coach.hide_hint()
		return
	if not _press.is_empty():
		_coach.hide_hint()
		return
	var found: Array = case_file.s["found"]
	if found.is_empty():
		if case_file.can_tap("flour"):
			_coach.gap = 60.0
			_coach.show_hint("Tap the white powder on the glove", view.get_global_rect().position + view.detail_point("flour"), "tap", "below")
		return
	if (case_file.s["links"] as Array).is_empty():
		var c: ClueCard = cards[0]
		var who: ResidentCard = people[str(case_file.candidates()[0])]
		_coach.gap = 50.0
		_coach.path_to = who.get_global_rect().get_center()
		_coach.show_hint("Drag the clue onto someone it might belong to", c.get_global_rect().get_center(), "path", "above")
		return
	if not _tut_turned:
		_coach.gap = 70.0
		_coach.show_hint("Now drag the glove sideways to turn it over", view.get_global_rect().get_center(), "drag_h", "above")
		return
	_finish_tutorial()


func _finish_tutorial() -> void:
	_coach.hide_hint()
	if App.state != "TUTORIAL":
		return
	Save.data["tutorial_complete"] = true
	App.set_state("PLAYING")
	Save.flush()
	say("Find every clue, try each one on each person, and return the glove when you're sure.")


# ---- leaving ------------------------------------------------------------------------------------------
func leave_to(screen: String) -> void:
	if _leaving:
		return
	_leaving = true
	_press = {}
	Save.flush()
	App.go(screen, {})


func leave_to_home() -> void:
	leave_to("home")


func on_back() -> bool:
	if not _selected.is_empty():
		_selected = ""
		_refresh()
		return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_press = {}
		if _ghost != null:
			_ghost.visible = false
