class_name CaseView
extends Control
## The inspection table: the object on a photo-backed table, turned as the
## player drags it, with a ring on each detail on the side facing the player
## (a dashed ring still to find, a tick once found). Answers "which detail is
## under this finger?" using the same positions it draws.

var case_file: CaseFile
var highlight: String = ""          # a detail a hint points at
var calm: bool = false

var _t: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, 220)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func object_center() -> Vector2:
	return size * Vector2(0.5, 0.5)


func object_half() -> Vector2:
	var s := minf(size.x * 0.42, size.y * 0.42)
	return Vector2(s, s)


func sx() -> float:
	return case_file.facing() if case_file != null else 1.0


## Screen position (local to this control) of a detail.
func detail_point(id: String) -> Vector2:
	var d := case_file.detail(id)
	return ObjectArt.detail_pos(object_center(), object_half(), sx(), float(d["x"]), float(d["y"]))


## The detail under a local point, if it is on the facing side and turned towards the player ("" if none).
func detail_at(p: Vector2) -> String:
	var best := ""
	var best_d := 40.0
	for id in case_file.detail_ids():
		if not case_file.can_tap(str(id)):
			continue
		var dist := p.distance_to(detail_point(str(id)))
		if dist < best_d:
			best_d = dist
			best = str(id)
	return best


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	# the table, and a photo card under the object (the close-up)
	Draw.rounded_rect(self, r, Pal.LINEN_PALE, 16.0)
	var card := r.grow(-10.0)
	Draw.shadow(self, card, 12.0, Vector2(0, 3), 6.0, 0.18)
	Draw.rounded_rect(self, card, Pal.PAPER, 12.0)
	Draw.glow(self, object_center(), object_half().x * 1.3, Color(1, 0.95, 0.85, 0.5), 14)
	if case_file == null:
		return
	ObjectArt.draw(self, str(case_file.def["object"]), case_file.side(), object_center(), object_half(), sx())
	# the details on the facing side
	for id in case_file.detail_ids():
		var d := case_file.detail(str(id))
		if str(d["side"]) != case_file.side() or sx() < 0.25:
			continue
		var p := detail_point(str(id))
		var a := clampf((sx() - 0.25) / 0.4, 0.0, 1.0)
		if case_file.is_found(str(id)):
			draw_circle(p, 11.0, Draw.alpha(Pal.SAGE_DEEP, a))
			draw_polyline(PackedVector2Array([p + Vector2(-5, 0), p + Vector2(-1.5, 4), p + Vector2(5, -4)]), Draw.alpha(Pal.WHITE, a), 2.5, true)
		else:
			var pulse := 0.0 if calm else 0.5 + 0.5 * sin(_t * 3.0 + float(p.x) * 0.05)
			var hot := str(id) == highlight
			var rr := 18.0 + pulse * 3.0 + (6.0 if hot else 0.0)
			var n := 14
			for k in n:
				if k % 2 == 0:
					Draw.arc(self, p, rr, TAU * float(k) / float(n), TAU * float(k + 1) / float(n), Draw.alpha(Pal.COCOA if not hot else Pal.ROSE, 0.85 * a), 2.5)
			draw_circle(p, 4.0, Draw.alpha(Pal.COCOA, 0.6 * a))
	# which side is up, as a word and an arrow (not only by looks)
	if UI.font_bold != null:
		var label := "FRONT" if case_file.side() == "front" else "BACK"
		Draw.text(self, UI.font_bold, Vector2(size.x * 0.5, size.y - 22.0), label, UI.fs(13), Pal.INK_SOFT)
