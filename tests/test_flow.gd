extends TestCase
## Boots the real main scene headless and walks the whole flow: BOOT -> HOME
## -> the shelf -> the first case (TUTORIAL: a detail, a card on a person, the
## object turned over) -> PLAYING -> PAUSED -> PLAYING -> the app closed with
## the case half done and reopened (it comes back exactly: T05) -> a wrong
## guess (the case goes on: T02) -> solved, paid once -> the journal -> HOME
## -> reset.

var _main: Node


func _wait(cond: Callable, max_frames: int = 1800) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _button(node_name: String) -> BaseButton:
	for n in tree.root.find_children(node_name, "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			return n
	return null


func _press(node_name: String) -> bool:
	var b := _button(node_name)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await tree.process_frame
	return true


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _boot() -> void:
	App.reset_for_tests()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add(_main)


func _close_app() -> void:
	Save.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_main.queue_free()
	await tree.process_frame
	await tree.process_frame
	App.reset_for_tests()


func _case() -> CaseFile:
	return App.current.get("case_file")


func _on(screen: String) -> bool:
	return await _wait(func() -> bool: return App.screen_name == screen and not App.transitioning)


func test_full_screen_flow_and_state_machine() -> void:
	Save.path_override = temp_path("flow")
	App.clock.synthetic = true
	App.clock.reset()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "boots to HOME")
	eq((_button("PlayButton") as Button).text, "PLAY", "a new player is offered PLAY")
	ok(App.state_log.has("BOOT>HOME"), "BOOT>HOME transition recorded")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("queue"), "the shelf")
	ok(await _press("Case1Button"), "the first case")
	ok(await _on("case"), "the counter")
	eq(App.state, "TUTORIAL", "a first visit is guided")
	var c := _case()

	# the guided touches, through the screen
	App.current.call("_tap_object", (App.current.get("view") as CaseView).detail_point("flour"))
	ok(c.is_found("flour"), "1: the flour is found")
	await tree.process_frame
	ok(_button("ClueFlourCard") != null, "and its card is in the evidence row")
	App.current.call("_link", "flour", "moretti")
	eq(c.link_result("flour", "moretti"), 1, "2: the card tried on Gus fits")
	c.turn(180.0)
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "3: turned over; the guide steps aside")
	ok(bool(_disk()["tutorial_complete"]), "and that is saved at once")

	# pause
	App.handle_back()
	eq(App.state, "PAUSED", "the back button pauses")
	ok(await _press("ResumeButton"), "Resume")
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "playing again")

	# a little more, then the app is closed mid-case
	App.current.call("_tap_object", (App.current.get("view") as CaseView).detail_point("ticket"))
	ok(c.is_found("ticket"), "the ticket is found on the back")
	App.current.call("_link", "ticket", "delgado")
	App.current.call("_on_hint")
	c.turn(33.0)
	var snapshot := c.s.duplicate(true)
	await tree.process_frame
	await _close_app()

	# ---- T05: reopened, exactly as it was
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "reopened to HOME")
	eq((_button("PlayButton") as Button).text, "CONTINUE", "CONTINUE is offered")
	ok(await _press("PlayButton"), "CONTINUE")
	ok(await _on("queue"), "the shelf")
	ok((_button("Case1Button") as Button).text.contains("2 of 3"), "the shelf says the glove is half done: %s" % (_button("Case1Button") as Button).text)
	ok(await _press("Case1Button"), "open it")
	ok(await _on("case"), "the counter")
	c = _case()
	eq(c.s, snapshot, "the case is exactly as it was left: turned the same, the same clues and cards, the same hint (T05)")

	# ---- T02: a wrong guess on the way, then solved
	CasePilot.face(c, "back")
	c.discover("tag")
	c.link("ticket", "delgado")
	c.link("flour", "delgado")
	c.link("tag", "delgado")
	no(c.can_propose("delgado"), "Rosa fits only one clue: she cannot even be named")
	c.link("ticket", "moretti")
	c.link("tag", "moretti")
	App.current.call("_on_return", "moretti")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "ReunionModal"), "the reunion")
	var done: Dictionary = App.current.get("last_complete")
	ok(bool(done["ok"]) and bool(done["first"]), "solved for the first time")
	eq(int(_disk()["desk"]["solved"]["c1"]), int(done["stars"]), "the stars are saved")
	no((_disk()["desk"]["progress"] as Dictionary).has("c1"), "and the half-done state is cleared")
	App.current.call("_solved")
	eq((Save.data["desk"]["solved"] as Dictionary).size(), 1, "solving again does nothing more")
	ok(await _press("JournalButton"), "the journal")
	ok(await _on("journal"), "the journal screen")
	var found_memory := false
	for n in App.current.find_children("*", "Label", true, false):
		if (n as Label).text.contains("nonna"):
			found_memory = true
	ok(found_memory, "the glove's memory is in the journal")
	App.handle_back()
	ok(await _on("home"), "home")

	# ---- reset
	Save.reset_progress()
	App.go("case", {"case": "c1"})
	ok(await _on("case"), "the counter after a reset")
	eq(App.state, "TUTORIAL", "the guide is offered again")
	eq(_case().s["found"], [], "a fresh glove")

	App.reset_for_tests()
	App.clock.synthetic = false
	App.clock.reset()
	Save.path_override = ""
