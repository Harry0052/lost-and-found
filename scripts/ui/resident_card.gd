class_name ResidentCard
extends PanelContainer
## One candidate: their portrait, their name, a mark for each clue tried
## against them (a tick when it fits, a cross when it doesn't, a dot when
## untried), and - once enough clues fit - the button to return the object.

signal picked(resident_id: String)
signal returned(resident_id: String)

var resident_id: String
var case_file: CaseFile
var drop_hot: bool = false
var return_button: KitButton
var _face: Button
var _marks: Control
var _mood: String = "calm"


func _init(p_case: CaseFile, p_resident_id: String) -> void:
	case_file = p_case
	resident_id = p_resident_id
	name = "Resident%s" % p_resident_id.to_pascal_case()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.x = 0
	add_theme_stylebox_override("panel", UI.box_style(Pal.PAPER, 12.0, 6.0))
	var col := UI.vbox(2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_face = Button.new()
	_face.name = "Pick%sButton" % p_resident_id.to_pascal_case()
	_face.focus_mode = Control.FOCUS_NONE
	_face.custom_minimum_size = Vector2(0, 78)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		_face.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_face.draw.connect(_draw_face)
	_face.pressed.connect(func() -> void: picked.emit(resident_id))
	col.add_child(_face)
	var r := case_file.resident(resident_id)
	var nm := UI.label(str(r["name"]), 15, Pal.INK, true)
	nm.custom_minimum_size.x = 0
	nm.clip_text = false
	nm.name = "Name"
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size.y = UI.fs(15) * 2.5
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm)
	_marks = Control.new()
	_marks.name = "Marks"
	_marks.custom_minimum_size = Vector2(0, 22)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	col.add_child(_marks)
	return_button = UI.button("Return", "primary")
	return_button.name = "Return%sButton" % p_resident_id.to_pascal_case()
	return_button.custom_minimum_size = Vector2(0, 48)
	return_button.fit_text = true    # shrinks its words to fit a narrow card rather than widening it
	return_button.pressed.connect(func() -> void: returned.emit(resident_id))
	col.add_child(return_button)


func refresh() -> void:
	var can := case_file.can_propose(resident_id)
	return_button.modulate.a = 1.0 if can else 0.0
	return_button.disabled = not can
	return_button.mouse_filter = Control.MOUSE_FILTER_STOP if can else Control.MOUSE_FILTER_IGNORE
	_face.queue_redraw()
	_marks.queue_redraw()


func set_mood(m: String) -> void:
	_mood = m
	_face.queue_redraw()


func _draw_face() -> void:
	var s := _face.size
	if drop_hot:
		Draw.rounded_rect(_face, Rect2(Vector2.ZERO, s), Draw.alpha(Pal.SAGE, 0.35), 10.0)
	var r := minf(s.x, s.y) * 0.42
	Draw.rounded_rect(_face, Rect2(Vector2(s.x * 0.5 - r * 1.05, s.y * 0.5 - r * 1.05), Vector2(r * 2.1, r * 2.1)), Pal.LINEN_PALE, r * 0.3)
	Portrait.draw(_face, Vector2(s.x * 0.5, s.y * 0.48), r, case_file.resident(resident_id)["look"], _mood)
	if (case_file.s["wrong"] as Array).has(resident_id):
		# a guessed-wrong mark: a small crossed circle in the corner
		var c := Vector2(s.x - 12.0, 12.0)
		draw_wrong(_face, c, 9.0)


static func draw_wrong(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, Pal.ROSE)
	ci.draw_line(c + Vector2(-r * 0.45, -r * 0.45), c + Vector2(r * 0.45, r * 0.45), Pal.WHITE, 2.0)
	ci.draw_line(c + Vector2(r * 0.45, -r * 0.45), c + Vector2(-r * 0.45, r * 0.45), Pal.WHITE, 2.0)


func _draw_marks() -> void:
	var found: Array = case_file.s["found"]
	var n := case_file.detail_ids().size()
	var gap := 22.0
	var x0 := _marks.size.x * 0.5 - gap * float(n - 1) * 0.5
	for i in n:
		var c := Vector2(x0 + float(i) * gap, _marks.size.y * 0.5)
		if i >= found.size():
			Draw.ring(_marks, c, 6.0, Pal.LINEN_DEEP, 1.5)
			continue
		match case_file.link_result(str(found[i]), resident_id):
			1:
				_marks.draw_circle(c, 8.0, Pal.SAGE_DEEP)
				_marks.draw_polyline(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(-1, 3), c + Vector2(4, -3)]), Pal.WHITE, 2.0, true)
			0:
				draw_wrong(_marks, c, 8.0)
			_:
				_marks.draw_circle(c, 3.0, Pal.COCOA_PALE)
