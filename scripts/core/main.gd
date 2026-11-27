extends Node
## Boot: load content and the save file, configure the UI kit, start the flow.

const HOW_TO_PLAY := "You run the lost-and-found counter on Bramble Lane. Each case is one lost thing.\n\nDrag the object sideways to turn it over (or tap Turn over). Each ringed spot is a detail: tap it and it becomes a clue card. There are three on every object, on both sides.\n\nDrag a clue card onto a person to see whether it fits them: a tick means it does, a cross means it doesn't. (You can also tap a card, then tap a person.) When enough clues fit someone, a Return button appears on their card.\n\nGuess wrong and you'll learn something useful; nothing is lost and the case goes on. Hints never take anything away. The first hint in a case is free; after that each costs a star, and you can play a solved case again for three stars.\n\nEvery case returns a memory to its owner, a decoration to your desk, and a little more about the neighbours to your journal."


func _ready() -> void:
	GameData.load_all()
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var body: FontFile = load("res://assets/fonts/Nunito-Variable.ttf")
	var hand: FontFile = load("res://assets/fonts/PatrickHand-Regular.ttf")
	UI.configure(Pal.ui(), UI.weight(body, 500), UI.weight(body, 800), hand, 18.0)
	UI.text_scale = 1.15 if bool(Save.setting("large_text", false)) else 1.0
	App.start(self, {
		"screens": {
			"home": load("res://scenes/home.tscn"),
			"queue": load("res://scenes/queue.tscn"),
			"case": load("res://scenes/case.tscn"),
			"journal": load("res://scenes/journal.tscn"),
		},
		"first": "home",
		"bg": Pal.CREAM,
		"pause_modal": _pause_modal,
		"how_to_play": _how_to_play,
		"version": "Lost & Found %s" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"credits": "Lost & Found\nGame design, stories, code, art and sound are original to this project.\n\nFonts: Nunito and Patrick Hand, used under the SIL Open Font License 1.1.",
	})


func _how_to_play() -> void:
	App.push_modal(Panels.text_modal("How to play", HOW_TO_PLAY))


func _pause_modal() -> KitModal:
	var m := KitModal.new("Paused", true, 340.0)
	var l := UI.label("Everything on the counter is kept exactly as it is.", 15, Pal.INK_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add(l)
	m.add_button("Resume", "primary", "resume", Callable(), "play")
	m.add_action("Settings", "secondary", func() -> void: Panels.open_settings(), "gear")
	m.add_action("Save & go home", "ghost", func() -> void:
		if App.current != null and App.current.has_method("leave_to_home"):
			App.current.call("leave_to_home")
		else:
			App.go("home", {}), "home", "PauseHome")
	return m
