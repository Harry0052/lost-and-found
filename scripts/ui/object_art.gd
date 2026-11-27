class_name ObjectArt
extends RefCounted
## The eight lost things, drawn as close-ups on the table: each has a front
## and a back, and is drawn squashed sideways as it turns (`sx` = how squarely
## it faces the player). Details sit at positions given from -1 to 1 across
## the object, the same numbers the case data uses, so a detail is drawn
## exactly where it is tapped.


## Draws `kind`'s `side` centred on `c`, `h` half-size, turned so it is `sx` (0..1) wide.
static func draw(ci: CanvasItem, kind: String, side: String, c: Vector2, h: Vector2, sx: float) -> void:
	ci.draw_set_transform(c, 0.0, Vector2(maxf(0.04, sx), 1.0))
	# a soft shadow on the table
	Draw.ellipse(ci, Vector2(0, h.y * 0.92), Vector2(h.x * 0.85, h.y * 0.1), Color(0, 0, 0, 0.16), 24)
	match kind:
		"glove":
			_glove(ci, side, h)
		"glasses":
			_glasses(ci, side, h)
		"bear":
			_bear(ci, side, h)
		"watch":
			_watch(ci, side, h)
		"folder":
			_folder(ci, side, h)
		"boot":
			_boot(ci, side, h)
		"keys":
			_keys(ci, side, h)
		"photo":
			_photo(ci, side, h)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The screen position of a detail at (x, y) on the object.
static func detail_pos(c: Vector2, h: Vector2, sx: float, x: float, y: float) -> Vector2:
	return c + Vector2(x * h.x * sx, y * h.y)


static func _p(h: Vector2, x: float, y: float) -> Vector2:
	return Vector2(x * h.x, y * h.y)


static func _text(ci: CanvasItem, at: Vector2, text: String, px: int, col: Color) -> void:
	if UI.font_display != null:
		Draw.text(ci, UI.font_display, at, text, px, col)


# ---- the glove ------------------------------------------------------------------------------------
static func _glove(ci: CanvasItem, side: String, h: Vector2) -> void:
	var wool := Color("B5473A")
	var dark := wool.darkened(0.25)
	var palm := Rect2(_p(h, -0.48, -0.2), _p(h, 0.96, 0.85))
	# fingers, then the thumb, then the palm and cuff
	for i in 4:
		var fx := -0.42 + float(i) * 0.24
		Draw.capsule(ci, _p(h, fx + 0.09, -0.15), _p(h, fx + 0.09, -0.72 + absf(float(i) - 1.5) * 0.08), h.x * 0.2, wool)
	Draw.capsule(ci, _p(h, -0.5, 0.15), _p(h, -0.82, -0.18), h.x * 0.2, wool)
	Draw.rounded_rect(ci, palm, wool, h.x * 0.25)
	var cuff := Rect2(_p(h, -0.46, 0.55), _p(h, 0.92, 0.32))
	Draw.rounded_rect(ci, cuff, dark, h.x * 0.08)
	for i in 9:
		var x := -0.42 + float(i) * 0.1
		ci.draw_line(_p(h, x, 0.58), _p(h, x, 0.84), wool.lightened(0.1), maxf(1.0, h.x * 0.025))
	# knit stitches
	for row in 6:
		for col in 5:
			var p := _p(h, -0.36 + float(col) * 0.18, -0.12 + float(row) * 0.12)
			Draw.arc(ci, p, h.x * 0.05, 0.2, PI - 0.2, wool.lightened(0.15), maxf(1.0, h.x * 0.02))
	if side == "front":
		# flour caught in the knit
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 26:
			var p := _p(h, -0.15 + rng.randf_range(-0.22, 0.22), -0.2 + rng.randf_range(-0.2, 0.2))
			ci.draw_circle(p, h.x * rng.randf_range(0.012, 0.03), Color(1, 1, 1, 0.85))
	else:
		# the ticket in the cuff and the stitched tag inside the wrist
		var t := Rect2(_p(h, -0.08, 0.22), _p(h, 0.3, 0.2))
		Draw.rounded_rect(ci, t, Pal.PAPER, 2.0)
		ci.draw_line(t.position + Vector2(t.size.x * 0.12, t.size.y * 0.35), t.position + Vector2(t.size.x * 0.85, t.size.y * 0.35), Pal.INK_SOFT, 1.0)
		_text(ci, t.get_center() + Vector2(0, t.size.y * 0.15), "5:10", int(maxf(9.0, h.y * 0.07)), Pal.INK)
		var tag := Rect2(_p(h, -0.24, -0.45), _p(h, 0.28, 0.2))
		Draw.rounded_rect(ci, tag, Pal.CREAM, 2.0)
		_text(ci, tag.get_center() + Vector2(0, h.y * 0.025), "G.M.", int(maxf(9.0, h.y * 0.09)), wool.darkened(0.3))


# ---- the spectacles --------------------------------------------------------------------------------
static func _glasses(ci: CanvasItem, side: String, h: Vector2) -> void:
	var frame := Color("4A3B33")
	if side == "front":
		for sx in [-1.0, 1.0]:
			var c := _p(h, 0.42 * sx, 0.0)
			ci.draw_circle(c, h.x * 0.36, Color(0.85, 0.92, 0.95, 0.55))
			# the magnified print behind a reading lens
			for k in 3:
				ci.draw_line(c + Vector2(-h.x * 0.22, -h.x * 0.12 + float(k) * h.x * 0.12), c + Vector2(h.x * 0.2, -h.x * 0.12 + float(k) * h.x * 0.12), Color(0.3, 0.26, 0.24, 0.5), maxf(2.0, h.x * 0.05))
			Draw.ring(ci, c, h.x * 0.36, frame, maxf(2.0, h.x * 0.06))
			Draw.arc(ci, c + Vector2(-h.x * 0.1, -h.x * 0.1), h.x * 0.22, PI * 1.1, PI * 1.5, Color(1, 1, 1, 0.7), maxf(1.5, h.x * 0.03))
		Draw.arc(ci, _p(h, 0.0, 0.02), h.x * 0.1, PI * 1.15, PI * 1.85, frame, maxf(2.0, h.x * 0.05))
		ci.draw_line(_p(h, -0.78, -0.08), _p(h, -0.98, -0.12), frame, maxf(2.0, h.x * 0.05))
		ci.draw_line(_p(h, 0.78, -0.08), _p(h, 0.98, -0.12), frame, maxf(2.0, h.x * 0.05))
	else:
		# the case, with its neck cord trailing
		var case_r := Rect2(_p(h, -0.85, -0.3), _p(h, 1.7, 0.75))
		Draw.rounded_rect(ci, case_r, Color("2F5D62"), h.y * 0.18)
		Draw.rounded_outline(ci, case_r, Color("23474B"), h.y * 0.18, maxf(1.5, h.x * 0.02))
		# a tea ring on the lid
		Draw.ring(ci, _p(h, -0.5, 0.25), h.x * 0.17, Color(0.45, 0.28, 0.15, 0.55), maxf(2.0, h.x * 0.035))
		var cord := PackedVector2Array()
		for i in 24:
			var k := float(i) / 23.0
			cord.append(_p(h, 0.35 + 0.45 * sin(k * PI * 1.6), -0.55 + k * 1.2))
		ci.draw_polyline(cord, Color("8A6F55"), maxf(2.0, h.x * 0.03), true)
		# ginger cat hairs on the cord
		for i in 7:
			var p := _p(h, 0.5 + 0.06 * float(i % 3), -0.05 + 0.06 * float(i))
			ci.draw_line(p, p + Vector2(h.x * 0.1, -h.x * 0.04), Color("E0893A"), 1.5)


# ---- the teddy bear ---------------------------------------------------------------------------------
static func _bear(ci: CanvasItem, side: String, h: Vector2) -> void:
	var fur := Color("B07A4E")
	var light := Color("D9AE84")
	Draw.ellipse(ci, _p(h, 0, 0.35), Vector2(h.x * 0.48, h.y * 0.42), fur, 28)
	for sx in [-1.0, 1.0]:
		Draw.ellipse(ci, _p(h, 0.52 * sx, 0.25), Vector2(h.x * 0.16, h.y * 0.24), fur.darkened(0.05), 18)
		Draw.ellipse(ci, _p(h, 0.28 * sx, 0.8), Vector2(h.x * 0.2, h.y * 0.14), fur.darkened(0.05), 18)
	# head and ears (the left one chewed)
	Draw.ellipse(ci, _p(h, 0, -0.38), Vector2(h.x * 0.38, h.y * 0.32), fur, 28)
	Draw.ellipse(ci, _p(h, 0.38, -0.62), Vector2(h.x * 0.14, h.y * 0.12), fur, 16)
	Draw.ellipse(ci, _p(h, 0.38, -0.62), Vector2(h.x * 0.07, h.y * 0.06), light, 12)
	var chewed := PackedVector2Array()
	for i in 12:
		var ang := TAU * float(i) / 12.0
		var rr := 0.14 * (0.72 if i % 2 == 0 and i < 7 else 1.0)
		chewed.append(_p(h, -0.38 + cos(ang) * rr, -0.62 + sin(ang) * rr * 0.86))
	ci.draw_colored_polygon(chewed, fur)
	if side == "front":
		Draw.ellipse(ci, _p(h, 0, 0.38), Vector2(h.x * 0.28, h.y * 0.26), light, 24)
		Draw.ellipse(ci, _p(h, 0, -0.28), Vector2(h.x * 0.17, h.y * 0.12), light, 18)
		ci.draw_circle(_p(h, 0, -0.33), h.x * 0.05, Color("2B1D16"))
		for sx in [-1.0, 1.0]:
			ci.draw_circle(_p(h, 0.15 * sx, -0.44), h.x * 0.045, Color("2B1D16"))
		# a purple crayon heart on the tummy
		var hc := _p(h, 0.3, 0.35)
		Draw.heart(ci, hc, h.x * 0.13, Color(0.55, 0.3, 0.7, 0.85))
	else:
		# the sewn name label
		var lab := Rect2(_p(h, -0.18, 0.02), _p(h, 0.36, 0.18))
		Draw.rounded_rect(ci, lab, Pal.PAPER, 2.0)
		Draw.dashed_line(ci, lab.position, lab.position + Vector2(lab.size.x, 0), Color("6A5B52"), 1.0, 3.0, 2.0)
		_text(ci, lab.get_center() + Vector2(0, h.y * 0.03), "L.C.", int(maxf(9.0, h.y * 0.1)), Color("3A6FA0"))


# ---- the pocket watch -------------------------------------------------------------------------------------
static func _watch(ci: CanvasItem, side: String, h: Vector2) -> void:
	var gold := Color("C99A3B")
	var r := minf(h.x, h.y) * 0.62
	var c := _p(h, 0.0, 0.08)
	# the chain and crown
	var chain := PackedVector2Array()
	for i in 14:
		chain.append(c + Vector2(-r * 0.2 - float(i) * r * 0.06, -r * 1.05 - sin(float(i) * 0.5) * r * 0.25))
	ci.draw_polyline(chain, gold.darkened(0.2), 2.0, true)
	Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.1, -r * 1.18), Vector2(r * 0.2, r * 0.2)), gold, 3.0)
	ci.draw_circle(c, r, gold)
	ci.draw_circle(c, r * 0.9, gold.lightened(0.15))
	if side == "front":
		# the face, and the open lid beside it with a stamp tucked in
		ci.draw_circle(c, r * 0.8, Pal.PAPER)
		for i in 12:
			var ang := TAU * float(i) / 12.0
			ci.draw_line(c + Vector2(cos(ang), sin(ang)) * r * 0.68, c + Vector2(cos(ang), sin(ang)) * r * 0.76, Pal.INK, 2.0)
		ci.draw_line(c, c + Vector2(r * 0.4, -r * 0.2), Pal.INK, 2.5)
		ci.draw_line(c, c + Vector2(-r * 0.1, -r * 0.6), Pal.INK, 2.0)
		var stamp := Rect2(_p(h, 0.22, 0.18), _p(h, 0.26, 0.26))
		Draw.rounded_rect(ci, stamp, Color("C76B5A"), 1.0)
		Draw.rounded_outline(ci, stamp.grow(-2.0), Pal.PAPER, 1.0, 1.5)
		# tea leaves caught in the hinge
		for i in 5:
			Draw.ellipse(ci, _p(h, -0.42 + float(i) * 0.03, -0.2 + float(i % 2) * 0.05), Vector2(h.x * 0.03, h.x * 0.015), Color("3B2A1A"), 8)
	else:
		# the engraved back
		Draw.ring(ci, c, r * 0.7, gold.darkened(0.15), 1.5)
		_text(ci, c + Vector2(0, -r * 0.05), "A.G.", int(maxf(12.0, r * 0.34)), gold.darkened(0.45))
		_text(ci, c + Vector2(0, r * 0.32), "always yours - O.", int(maxf(9.0, r * 0.14)), gold.darkened(0.45))


# ---- the music folder ---------------------------------------------------------------------------------------
static func _folder(ci: CanvasItem, side: String, h: Vector2) -> void:
	var cover := Color("2E3F5C")
	var r := Rect2(_p(h, -0.8, -0.85), _p(h, 1.6, 1.7))
	Draw.rounded_rect(ci, r, cover, 6.0)
	if side == "front":
		# open: sheet music with staves, and the schedule on top
		var sheet := r.grow(-h.x * 0.08)
		Draw.rounded_rect(ci, sheet, Pal.PAPER, 3.0)
		_text(ci, Vector2(sheet.get_center().x, sheet.position.y + h.y * 0.12), "Violin II", int(maxf(10.0, h.y * 0.09)), Pal.INK)
		for st in 4:
			var y0 := sheet.position.y + h.y * (0.28 + 0.3 * float(st))
			for l in 5:
				var y := y0 + float(l) * h.y * 0.035
				ci.draw_line(Vector2(sheet.position.x + 6, y), Vector2(sheet.end.x - 6, y), Color(0.3, 0.26, 0.24, 0.6), 1.0)
			for n in 6:
				var nx := sheet.position.x + 14.0 + float(n) * (sheet.size.x - 28.0) / 6.0
				Draw.ellipse(ci, Vector2(nx, y0 + float((n * 3) % 5) * h.y * 0.035), Vector2(h.x * 0.035, h.y * 0.022), Pal.INK, 8)
		var sched := Rect2(_p(h, 0.08, 0.2), _p(h, 0.62, 0.48))
		Draw.shadow(ci, sched, 3.0, Vector2(0, 2), 3.0, 0.2)
		Draw.rounded_rect(ci, sched, Color("FFF3C4"), 2.0)
		_text(ci, sched.get_center() + Vector2(0, -sched.size.y * 0.18), "REHEARSAL", int(maxf(9.0, h.y * 0.06)), Pal.INK)
		_text(ci, sched.get_center() + Vector2(0, sched.size.y * 0.2), "10 pm - 12", int(maxf(9.0, h.y * 0.07)), Pal.ROSE)
	else:
		# the back: a pocket with a card peeking out
		var pocket := Rect2(_p(h, -0.68, -0.15), _p(h, 1.36, 0.85))
		Draw.rounded_rect(ci, pocket, cover.lightened(0.1), 4.0)
		var card := Rect2(_p(h, -0.35, -0.05), _p(h, 0.7, 0.4))
		Draw.rounded_rect(ci, card, Pal.PAPER, 3.0)
		Draw.rounded_rect(ci, Rect2(card.position + Vector2(4, 4), Vector2(card.size.y - 8, card.size.y - 8)), Pal.LINEN, 2.0)
		_text(ci, card.position + Vector2(card.size.x * 0.65, card.size.y * 0.45), "STUDENT", int(maxf(9.0, h.y * 0.06)), Pal.INK)


# ---- the boot ----------------------------------------------------------------------------------------------
static func _boot(ci: CanvasItem, side: String, h: Vector2) -> void:
	var leather := Color("6B4A35")
	if side == "front":
		var body := PackedVector2Array([_p(h, -0.4, -0.8), _p(h, 0.15, -0.8), _p(h, 0.2, 0.25), _p(h, 0.85, 0.45), _p(h, 0.9, 0.7), _p(h, -0.45, 0.7)])
		ci.draw_colored_polygon(body, leather)
		Draw.rounded_rect(ci, Rect2(_p(h, -0.5, 0.65), _p(h, 1.45, 0.16)), Color("2B2420"), 4.0)
		# laces, and the whistle on them
		for i in 5:
			var y := -0.6 + float(i) * 0.18
			ci.draw_line(_p(h, -0.05, y), _p(h, 0.12, y + 0.06), Pal.CREAM, 2.0)
		ci.draw_line(_p(h, -0.05, -0.3), _p(h, -0.25, -0.35), Pal.CREAM, 1.5)
		Draw.rounded_rect(ci, Rect2(_p(h, -0.42, -0.42), _p(h, 0.2, 0.12)), Color("B8B8B0"), 3.0)
		# mud on the toe and sole: dark garden soil
		for i in 9:
			Draw.ellipse(ci, _p(h, 0.05 + float(i) * 0.08, 0.5 + float(i % 3) * 0.06), Vector2(h.x * 0.08, h.y * 0.05), Color("3A2A1E"), 10)
	else:
		# looking into the heel: the size inside
		Draw.ellipse(ci, _p(h, 0, 0.05), Vector2(h.x * 0.6, h.y * 0.8), leather, 28)
		Draw.ellipse(ci, _p(h, 0, 0.0), Vector2(h.x * 0.46, h.y * 0.66), Color("3A2A20"), 28)
		Draw.ellipse(ci, _p(h, 0, 0.35), Vector2(h.x * 0.3, h.y * 0.2), Pal.LINEN_DEEP, 20)
		_text(ci, _p(h, 0, 0.38), "13", int(maxf(12.0, h.y * 0.16)), Pal.INK)


# ---- the keys ----------------------------------------------------------------------------------------------
static func _keys(ci: CanvasItem, side: String, h: Vector2) -> void:
	var steel := Color("A9B0B5")
	var ring_c := _p(h, 0.0, -0.45)
	Draw.ring(ci, ring_c, h.x * 0.22, steel.darkened(0.2), maxf(2.0, h.x * 0.05))
	if side == "front":
		for i in 5:
			var ang := PI * 0.25 + float(i) * PI * 0.12
			var a := ring_c + Vector2(cos(ang), sin(ang)) * h.x * 0.22
			var b := a + Vector2(cos(ang), sin(ang)) * h.y * 0.75
			ci.draw_line(a, b, steel if i != 1 else Color("C99A3B"), maxf(3.0, h.x * 0.07))
			ci.draw_circle(a, h.x * 0.08, steel.darkened(0.1))
		# the big depot key
		var dk := _p(h, -0.3, 0.2)
		ci.draw_circle(dk + Vector2(0, -h.y * 0.25), h.x * 0.12, Color("8E7C5A"))
		ci.draw_line(dk + Vector2(0, -h.y * 0.15), dk + Vector2(0, h.y * 0.35), Color("8E7C5A"), maxf(4.0, h.x * 0.09))
		# the sunglasses charm
		var sc := _p(h, 0.35, -0.3)
		for sx in [-1.0, 1.0]:
			Draw.ellipse(ci, sc + Vector2(sx * h.x * 0.08, 0), Vector2(h.x * 0.07, h.y * 0.05), Color("1F1F24"), 12)
		ci.draw_line(sc + Vector2(-h.x * 0.02, -h.y * 0.01), sc + Vector2(h.x * 0.02, -h.y * 0.01), Color("1F1F24"), 2.0)
	else:
		# the leather fob, stamped
		var fob := Rect2(_p(h, -0.32, -0.25), _p(h, 0.64, 0.7))
		Draw.rounded_rect(ci, fob, Color("7C4A2D"), h.x * 0.12)
		Draw.rounded_outline(ci, fob.grow(-4.0), Color("A86F48"), h.x * 0.1, 1.5)
		_text(ci, fob.get_center() + Vector2(0, h.y * 0.04), "R.D.", int(maxf(12.0, h.y * 0.14)), Color("E8C9A6"))


# ---- the photograph -------------------------------------------------------------------------------------------
static func _photo(ci: CanvasItem, side: String, h: Vector2) -> void:
	var r := Rect2(_p(h, -0.8, -0.75), _p(h, 1.6, 1.5))
	Draw.rounded_rect(ci, r, Color("F2E9D8"), 3.0)
	if side == "front":
		var pic := r.grow(-h.x * 0.08)
		Draw.v_gradient(ci, pic, [Color("C9A97F"), Color("8C6A4A")])
		# a piano and a young woman laughing at it
		Draw.rounded_rect(ci, Rect2(pic.position + Vector2(pic.size.x * 0.1, pic.size.y * 0.55), Vector2(pic.size.x * 0.55, pic.size.y * 0.3)), Color("3A2A20"), 3.0)
		for k in 8:
			ci.draw_line(pic.position + Vector2(pic.size.x * (0.13 + 0.06 * float(k)), pic.size.y * 0.58), pic.position + Vector2(pic.size.x * (0.13 + 0.06 * float(k)), pic.size.y * 0.66), Color("E8DCC4"), 2.0)
		var head := pic.position + pic.size * Vector2(0.72, 0.38)
		ci.draw_circle(head, pic.size.x * 0.08, Color("E0C09A"))
		Draw.ellipse(ci, head + Vector2(0, -pic.size.x * 0.03), Vector2(pic.size.x * 0.1, pic.size.x * 0.07), Color("4A3426"), 16)
		ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-pic.size.x * 0.12, pic.size.y * 0.42), head + Vector2(pic.size.x * 0.12, pic.size.y * 0.42), head + Vector2(0, pic.size.x * 0.06)]), Color("7A9AB0"))
		# a pressed lavender sprig in the corner
		var lv := _p(h, -0.42, 0.42)
		ci.draw_line(lv, lv + Vector2(h.x * 0.22, -h.y * 0.22), Color("5E7A50"), 2.0)
		for k in 5:
			ci.draw_circle(lv + Vector2(h.x * 0.04 * float(k + 1), -h.y * 0.045 * float(k + 1)), h.x * 0.03, Color("8E7CC3"))
	else:
		_text(ci, r.get_center() + Vector2(0, -h.y * 0.1), "O.P. & A.G.", int(maxf(12.0, h.y * 0.13)), Color("4A5A7A"))
		_text(ci, r.get_center() + Vector2(0, h.y * 0.12), "summer fair, 1968", int(maxf(10.0, h.y * 0.09)), Color("4A5A7A"))
		_text(ci, r.get_center() + Vector2(0, h.y * 0.32), "Always yours.", int(maxf(10.0, h.y * 0.09)), Color("4A5A7A"))
