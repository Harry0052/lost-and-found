extends Bot
## Captures the store-listing screenshots at full device resolution.
##   tools/run_bot.sh bot_store_shots.gd store/screenshots 430x932

const SIZE := Vector2i(1290, 2796)


func _case() -> CaseFile:
	return App.current.get("case_file")


func _view() -> CaseView:
	return App.current.get("view")


## Finds the clues on `sides` and tries every card on every person (as the reference player would).
func _work(sides: Array, link: bool = true) -> void:
	var c := _case()
	for side in sides:
		CasePilot.face(c, str(side))
		await wait(0.2)
		for id in c.detail_ids():
			if c.can_tap(str(id)) and not c.is_found(str(id)):
				App.current.call("_tap_object", _view().detail_point(str(id)))
				await wait(0.15)
	if link:
		for id in c.s["found"]:
			for r in c.candidates():
				c.link(str(id), str(r))
	await wait(0.5)


func _return_owner() -> void:
	await tap_node("Return%sButton" % str(_case().def["owner"]).to_pascal_case())
	await wait_for("ReunionModal")
	await wait(1.2)


func run() -> void:
	await wait_state("HOME")
	await wait(1.5)
	await shot_hires("01_the_counter", SIZE)
	App.go("case", {"case": "c1"})
	await wait_screen("case")
	await wait(1.2)
	await shot_hires("02_a_knitted_glove", SIZE)
	# the guide has had its moment: the later shots show the counter without it
	Save.data["tutorial_complete"] = true
	App.set_state("PLAYING")
	await _work(["front"], false)
	var c := _case()
	c.link("flour", "moretti")
	c.link("flour", "delgado")
	c.link("flour", "moss")
	App.current.call("say", "Fits Gus: smells of fresh bread.")
	await wait(0.6)
	await shot_hires("03_does_it_fit", SIZE)
	c.turn(140.0)
	await wait(0.5)
	await shot_hires("04_turn_it_over", SIZE)
	await _work(["back"])
	await _return_owner()
	await shot_hires("05_a_warm_memory", SIZE)
	await tap_node("NextButton")
	await wait_screen("case")
	await wait(0.6)
	# the spectacles: a wrong guess, and what it teaches
	await _work(["front", "back"], false)
	c = _case()
	for id in c.s["found"]:
		c.link(str(id), "pemberton")
		c.link(str(id), "grey")
	await wait(0.4)
	await tap_node("ReturnPembertonButton")
	await wait(0.8)
	await shot_hires("06_not_quite", SIZE)
	await _work(["front", "back"])
	await _return_owner()
	await tap_node("NextButton")
	await wait_screen("case")
	# the rest of the street
	var guard := 0
	while App.screen_name == "case" and guard < 8:
		guard += 1
		await wait(0.4)
		if str(_case().def["id"]) == "c4":
			await _work(["front"], false)
			await wait(0.6)
			await shot_hires("07_the_pocket_watch", SIZE)
		await _work(["front", "back"])
		await _return_owner()
		if str(_case().def["id"]) == "c8":
			await shot_hires("08_lost_and_found_again", SIZE)
		await tap_node("NextButton")
		await wait(0.8)
	await wait_screen("journal")
	await wait(1.0)
	await shot_hires("09_the_journal", SIZE)
	App.go("home", {})
	await wait_screen("home")
	await wait(1.5)
	await shot_hires("10_a_full_desk", SIZE)
