class_name ClueCard
extends Button
## One clue in the evidence row: a paper card with its short note. Drag it
## onto a person to see whether it fits them, or tap it to read the full note
## and then tap a person. An empty slot shows where a clue is still to be found.

var detail_id: String = ""
var short_text: String = ""
var selected: bool = false
var hinted: bool = false
var _t: float = 0.0


func _init(p_detail_id: String = "", p_short: String = "") -> void:
	detail_id = p_detail_id
	short_text = p_short
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(90, 76 + 10.0 * (UI.text_scale - 1.0) / 0.15)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_text = true
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if detail_id.is_empty():
		mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if hinted:
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-2.0)
	if detail_id.is_empty():
		Draw.rounded_rect(self, r, Draw.alpha(Pal.LINEN, 0.45), 8.0)
		var pts := Draw.rounded_points(r, 8.0)
		for i in range(0, pts.size() - 1, 2):
			draw_line(pts[i], pts[i + 1], Pal.COCOA_PALE, 1.5)
		if UI.font_bold != null:
			Draw.text(self, UI.font_bold, r.get_center() + Vector2(0, 2), "?", UI.fs(20), Pal.COCOA_PALE)
		return
	var tilt := -0.02 if detail_id.hash() % 2 == 0 else 0.025
	draw_set_transform(r.get_center(), tilt, Vector2.ONE)
	var rr := Rect2(-r.size * 0.5, r.size)
	Draw.shadow(self, rr, 8.0, Vector2(0, 2), 4.0, 0.22)
	Draw.rounded_rect(self, rr, Pal.PAPER, 6.0)
	# a strip of tape at the top
	Draw.rounded_rect(self, Rect2(Vector2(-14, rr.position.y - 4.0), Vector2(28, 10)), Draw.alpha(Pal.SAGE_PALE, 0.9), 2.0)
	if selected or hinted:
		var a := 1.0 if selected else 0.5 + 0.5 * sin(_t * 5.0)
		Draw.rounded_outline(self, rr.grow(2.0), Draw.alpha(Pal.SAGE_DEEP if selected else Pal.ROSE, a), 7.0, 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if UI.font_display == null:
		return
	# the note, wrapped onto up to three lines, never smaller than 15 px (handwriting reads small)
	var px := UI.fs(18)
	var lines := _wrap(short_text, px, r.size.x - 12.0)
	while lines.size() > 3 and px > 15:
		px -= 1
		lines = _wrap(short_text, px, r.size.x - 12.0)
	var lh := UI.font_display.get_height(px) * 0.92
	var y0 := r.get_center().y - lh * float(lines.size()) * 0.5 + UI.font_display.get_ascent(px)
	for i in lines.size():
		var w := UI.font_display.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(UI.font_display, Vector2(r.get_center().x - w * 0.5, y0 + float(i) * lh), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.INK)


func _wrap(text: String, px: int, max_w: float) -> PackedStringArray:
	var out: PackedStringArray = []
	var line := ""
	for word in text.split(" "):
		var trial := word if line.is_empty() else line + " " + word
		if UI.font_display.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > max_w and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = trial
	if not line.is_empty():
		out.append(line)
	return out
