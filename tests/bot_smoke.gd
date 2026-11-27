extends Bot
## Play-test bot: starts the real game and plays it with real touch events -
## the guided first case (a tap on a detail, a clue card dragged onto a
## person, the glove dragged round), a detail tapped twice (T01), a person who
## cannot be named without evidence (T03), a hint (T04), the app sent to the
## background mid-case (T05), a wrong guess (T02), all eight reunions, the
## journal and the desks - and on every screen, every piece of text checked
## for size and contrast (T06).
##   tools/run_bot.sh bot_smoke.gd <shots dir> 390x844

const MIN_PX := 13


func _case() -> CaseFile:
	return App.current.get("case_file")


func _view() -> CaseView:
	return App.current.get("view")


func _text(node_name: String) -> String:
	var n := find(node_name)
	if n is Label:
		return (n as Label).text
	if n is Button:
		return (n as Button).text
	return ""


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.store.path, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _coach_text() -> String:
	var coach: Array = App.current.find_children("*", "Coach", true, false)
	if coach.is_empty() or not (coach[0] as Coach).is_showing():
		return ""
	return (coach[0] as Coach).text


func _tap_detail(id: String) -> void:
	await tap(_view().get_global_rect().position + _view().detail_point(id))
	await wait(0.3)


func _drag_card(detail_id: String, resident_id: String) -> void:
	var card := find("Clue%sCard" % detail_id.to_pascal_case())
	var who := find("Resident%s" % resident_id.to_pascal_case())
	if card == null or who == null:
		fail("cannot drag %s onto %s" % [detail_id, resident_id])
		return
	await drag(card.get_global_rect().get_center(), who.get_global_rect().get_center() + Vector2(0, -30), 0.4, 12)
	await wait(0.3)


func _turn_to(side: String) -> void:
	if _case().side() != side:
		await tap_node("TurnButton")
		await wait_until(func() -> bool: return _case().side() == side and _case().facing() > 0.97, 3.0)
		await wait(0.2)


## Finds every detail and tries every card on every person, all with real touches.
func _investigate() -> void:
	var c := _case()
	for side in ["front", "back"]:
		await _turn_to(side)
		for id in c.detail_ids():
			if str(c.detail(str(id))["side"]) == side and not c.is_found(str(id)):
				await _tap_detail(str(id))
	for id in c.s["found"].duplicate():
		for r in c.candidates():
			if c.link_result(str(id), str(r)) < 0:
				await _drag_card(str(id), str(r))


## T06: every visible label and button on screen is big enough and stands out from what it sits on.
func _audit_text(where: String) -> void:
	var small: PackedStringArray = []
	var faint: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.5 or c.get_global_rect().size.x < 1.0:
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges().is_empty():
			continue
		var px := c.get_theme_font_size("font_size")
		if px < MIN_PX:
			small.append("'%s' %d px" % [text.left(24), px])
		var fg := c.get_theme_color("font_color")
		var bg := _background(c)
		var ratio := _contrast(fg, bg)
		var need := 3.0 if px >= 19 else 4.5
		if ratio < need:
			faint.append("'%s' %.1f:1" % [text.left(24), ratio])
	expect(small.is_empty(), "%s: no text smaller than %d px %s" % [where, MIN_PX, ", ".join(small)])
	expect(faint.is_empty(), "%s: every text has enough contrast %s" % [where, ", ".join(faint)])


func _background(c: Control) -> Color:
	var node: Node = c
	while node != null:
		if node is Button:
			var sb := (node as Button).get_theme_stylebox("normal")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		if node is PanelContainer:
			var sb := (node as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		node = node.get_parent()
	return Pal.CREAM


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func run() -> void:
	step("cold start: the counter")
	await wait_state("HOME")
	await wait(0.8)
	audit_layout()
	_audit_text("home")
	await shot("home")
	expect(_text("PlayButton") == "PLAY", "a new player is offered PLAY")

	step("settings from home")
	await tap_node("SettingsButton")
	await wait_for("SettingsModal")
	await wait(0.4)
	audit_layout()
	_audit_text("settings")
	await tap_node("ReducedMotionToggle")
	expect(bool(Save.setting("reduced_motion")), "reduce-motion toggle switches on")
	await tap_node("ReducedMotionToggle")
	expect(not bool(Save.setting("reduced_motion")), "and off again")
	var slider := await wait_for("SfxSlider")
	if slider != null:
		var r := slider.get_global_rect()
		await drag(Vector2(r.position.x + r.size.x * 0.9, r.get_center().y), Vector2(r.position.x + r.size.x * 0.3, r.get_center().y), 0.2)
		expect(float(Save.setting("sfx")) < 0.6, "dragging the SFX slider lowers the volume (now %.2f)" % float(Save.setting("sfx")))
	await tap_node("DoneButton")
	await wait(0.3)

	# ---- the first case, guided ------------------------------------------------------------------------
	step("the shelf, then the first case")
	await tap_node("PlayButton")
	await wait_screen("queue")
	await wait(0.4)
	audit_layout()
	_audit_text("the shelf")
	await shot("shelf")
	await tap_node("Case1Button")
	await wait_screen("case")
	var started := App.clock.now()
	await wait(0.8)
	audit_layout()
	_audit_text("the counter")
	var c := _case()
	expect(App.state == "TUTORIAL", "a first visit starts in TUTORIAL state")
	expect(_coach_text().contains("powder"), "within a second the guide points at a detail: %s" % _coach_text())
	await shot("tutorial_tap")
	await _tap_detail("flour")
	expect(c.is_found("flour"), "touch 1: tapping the powder finds a clue")
	expect(_text("NoteLabel").contains("bread"), "and the note says what it is: %s" % _text("NoteLabel"))

	step("a detail tapped twice is found once (T01)")
	await _tap_detail("flour")
	expect(c.s["found"] == ["flour"], "still one clue")
	expect(_text("NoteLabel").contains("Already"), "the note says it is already in the evidence: %s" % _text("NoteLabel"))
	await wait(0.4)
	expect(_coach_text().contains("Drag the clue"), "the guide shows the drag: %s" % _coach_text())
	await shot("tutorial_drag")
	await _drag_card("flour", "moretti")
	expect(c.link_result("flour", "moretti") == 1, "touch 2: the card dragged onto Gus fits him")
	expect(_text("NoteLabel").contains("Fits Gus"), "and says so: %s" % _text("NoteLabel"))
	await wait(0.4)
	expect(_coach_text().contains("turn it over"), "the guide shows the turn: %s" % _coach_text())
	var vr := _view().get_global_rect()
	await drag(vr.get_center() + Vector2(-80, 0), vr.get_center() + Vector2(100, 0), 0.4, 12)
	await wait_until(func() -> bool: return c.side() == "back" and c.facing() > 0.97, 3.0)
	expect(c.side() == "back", "touch 3: dragging sideways turns the glove over (and it settles flat)")
	await wait_until(func() -> bool: return App.state == "PLAYING", 3.0)
	expect(App.state == "PLAYING", "the tutorial is over")
	var took := App.clock.now() - started
	expect(took < 20.0, "the three guided touches took %.1f s of play" % took)
	expect(bool(_disk()["tutorial_complete"]), "tutorial completion is saved")
	await shot("back_of_the_glove")

	step("no owner without evidence (T03)")
	await _tap_detail("ticket")
	await _drag_card("ticket", "delgado")
	expect(c.link_result("ticket", "delgado") == 1, "the early ticket fits Rosa too")
	var ret := find("ReturnDelgadoButton")
	expect(ret == null or ret.modulate.a < 0.5, "one fitting clue is not enough: no Return button for Rosa")
	expect(not c.can_propose("delgado"), "and the rules agree")

	step("a hint takes nothing away (T04)")
	var before := c.s.duplicate(true)
	await tap_node("HintButton")
	await wait(0.3)
	expect(c.s["found"] == before["found"] and c.s["links"] == before["links"], "the hint kept every clue and card")
	expect(not _text("NoteLabel").is_empty() and not _text("NoteLabel").contains("Gus"), "the hint nudges without naming the owner: %s" % _text("NoteLabel"))
	expect(c.stars() == 3, "the first hint is free")
	await shot("hint")

	step("the app sent to the background mid-case (T05)")
	App.notification(NOTIFICATION_APPLICATION_PAUSED)
	Save.notification(NOTIFICATION_APPLICATION_PAUSED)
	await wait_frames(4)
	expect(App.state == "PAUSED", "backgrounding the app pauses")
	expect(_disk()["desk"]["progress"]["c1"] == c.s, "the save holds the case exactly as it is on screen")
	await tap_node("ResumeButton")
	await wait(0.4)

	step("solve the glove with real touches")
	await _investigate()
	await wait(0.3)
	var gus := find("ReturnMorettiButton")
	expect(gus != null and gus.modulate.a > 0.5, "with every clue fitting, Gus has a Return button")
	audit_layout()
	_audit_text("the counter, every clue found")
	await shot("all_clues")
	await tap_node("ReturnMorettiButton")
	await wait_for("ReunionModal")
	await wait(0.6)
	audit_layout()
	_audit_text("the reunion")
	await shot("reunion")
	expect(find("NewDecoration") != null and find("NewConnection") != null, "the reunion shows the new decoration and connection")
	expect(int(_disk()["desk"]["solved"]["c1"]) == 3, "three stars, saved")
	await tap_node("NextButton")
	await wait_screen("case")
	await wait(0.6)

	# ---- a wrong guess -----------------------------------------------------------------------------------------
	step("case 2: a wrong guess teaches and the case goes on (T02)")
	c = _case()
	await _tap_detail("lenses")
	await _turn_to("back")
	await _tap_detail("hair")
	await _drag_card("lenses", "pemberton")
	await _drag_card("hair", "pemberton")
	expect(c.can_propose("pemberton"), "two clues fit Odette: she can be named")
	await tap_node("ReturnPembertonButton")
	await wait(0.4)
	expect(not bool(c.s["solved"]), "but she is not the owner")
	expect(_text("NoteLabel").contains("lavender"), "the lesson points at what doesn't fit: %s" % _text("NoteLabel"))
	await shot("wrong_guess")
	await _investigate()
	await tap_node("ReturnMossButton")
	await wait_for("ReunionModal")
	await wait(0.4)
	expect(bool(c.s["solved"]), "Hattie gets her glasses")
	await tap_node("NextButton")
	await wait_screen("case")

	# ---- the rest of the cases, all by touch -------------------------------------------------------------------
	step("the other six cases")
	var guard := 0
	while App.screen_name == "case" and guard < 8:
		guard += 1
		await wait(0.5)
		c = _case()
		await _investigate()
		var owner := str(c.def["owner"])
		await tap_node("Return%sButton" % owner.to_pascal_case())
		await wait_for("ReunionModal")
		await wait(0.5)
		if str(c.def["id"]) == "c8":
			expect(find("Reveal") != null and _text("Reveal").contains("Albert"), "the last reunion reveals who A.G. was")
			await shot("the_reveal")
		await tap_node("NextButton")
		await wait(0.8)
	expect((_disk()["desk"]["solved"] as Dictionary).size() == 8, "all eight cases solved and saved")
	await wait_screen("journal")
	await wait(0.6)
	audit_layout()
	_audit_text("the journal")
	await shot("journal")
	expect(find("RevealCard") != null, "the journal keeps the secret of Bramble Lane")

	step("a new desk")
	App.handle_back()
	await wait_screen("home")
	await wait(0.4)
	await tap_node("DeskButton")
	await wait_for("DeskModal")
	_audit_text("the desks")
	await tap_node("SkinSageButton")
	await wait(0.4)
	expect(str(_disk()["desk"]["skin"]) == "sage", "the sage desk is chosen and saved")
	await wait(0.4)
	audit_layout()
	_audit_text("home, at the end")
	await shot("home_end")
	expect(_text("PlayButton") == "CONTINUE", "home offers CONTINUE")
	expect(_text("ProgressLine").contains("Every case"), "and says every case is solved: %s" % _text("ProgressLine"))
	audit_touch_targets()
