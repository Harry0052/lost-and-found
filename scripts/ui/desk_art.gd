class_name DeskArt
extends RefCounted
## The counter seen from above: the desk top in its skin, the bell, and every
## decoration earned so far, each in its own spot.

const SKINS := {
	"oak": [Color("B98456"), Color("9C6A42")],
	"sage": [Color("8DAB9F"), Color("6F8F83")],
	"lamplight": [Color("6B4A3A"), Color("4E352A")],
}
const SPOTS := {
	"bread_basket": Vector2(0.18, 0.3), "book_stack": Vector2(0.82, 0.28), "small_bear": Vector2(0.12, 0.72),
	"stamp_album": Vector2(0.5, 0.18), "music_stand": Vector2(0.86, 0.66), "potted_rose": Vector2(0.32, 0.86),
	"toy_bus": Vector2(0.66, 0.88), "photo_frame": Vector2(0.5, 0.5),
}


static func desk(ci: CanvasItem, r: Rect2, skin: String, decos: Array, t: float) -> void:
	if r.size.x < 40.0 or r.size.y < 40.0:
		return    # not laid out yet
	var cols: Array = SKINS.get(skin, SKINS["oak"])
	Draw.rounded_rect(ci, r, cols[0], 18.0)
	# wood grain
	for i in 9:
		var y := r.position.y + r.size.y * (float(i) + 0.5) / 9.0
		var pts := PackedVector2Array()
		var x := r.position.x + 8.0
		while x < r.end.x - 8.0:
			pts.append(Vector2(x, y + sin(x * 0.03 + float(i)) * 3.0))
			x += 10.0
		ci.draw_polyline(pts, Draw.alpha(cols[1], 0.5), 1.5, true)
	if skin == "lamplight":
		Draw.glow(ci, r.position + r.size * Vector2(0.75, 0.25), r.size.x * 0.6, Color(1.0, 0.8, 0.45, 0.28), 16)
	# the counter bell
	var bc := r.position + r.size * Vector2(0.5, 0.78)
	var s := minf(r.size.x, r.size.y) * 0.08
	Draw.ellipse(ci, bc + Vector2(0, s * 0.6), Vector2(s * 1.4, s * 0.35), Color("3A3A3A"), 20)
	Draw.arc(ci, bc, s, PI, TAU, Color("D9B04A"), s * 0.9)
	ci.draw_circle(bc + Vector2(0, -s * 1.05), s * 0.18, Color("D9B04A"))
	for d in decos:
		var at: Vector2 = SPOTS.get(str(d), Vector2(0.5, 0.5))
		decoration(ci, str(d), r.position + r.size * at, s * 1.6)


static func decoration(ci: CanvasItem, id: String, c: Vector2, s: float) -> void:
	Draw.ellipse(ci, c + Vector2(0, s * 0.55), Vector2(s * 0.7, s * 0.18), Color(0, 0, 0, 0.18), 16)
	match id:
		"bread_basket":
			Draw.ellipse(ci, c + Vector2(0, s * 0.25), Vector2(s * 0.7, s * 0.35), Color("C08A4C"), 18)
			for k in 3:
				Draw.ellipse(ci, c + Vector2(-s * 0.3 + float(k) * s * 0.3, 0), Vector2(s * 0.22, s * 0.16), Color("E3B26A"), 12)
		"book_stack":
			for k in 3:
				Draw.rounded_rect(ci, Rect2(c + Vector2(-s * 0.55 + float(k) * s * 0.05, s * 0.3 - float(k) * s * 0.25), Vector2(s * 1.0, s * 0.22)), [Pal.SAGE_DEEP, Pal.ROSE, Pal.COCOA][k], 2.0)
		"small_bear":
			Draw.ellipse(ci, c + Vector2(0, s * 0.2), Vector2(s * 0.32, s * 0.35), Color("C49A6C"), 16)
			ci.draw_circle(c + Vector2(0, -s * 0.25), s * 0.25, Color("C49A6C"))
			for sx in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(sx * s * 0.2, -s * 0.45), s * 0.1, Color("C49A6C"))
		"stamp_album":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.6, s * 0.4), Vector2(s * 1.2, s * 0.8)), Color("5B3A6E"), 3.0)
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.2, s * 0.2), Vector2(s * 0.4, s * 0.4)), Pal.ROSE, 1.0)
		"music_stand":
			ci.draw_line(c + Vector2(0, -s * 0.1), c + Vector2(0, s * 0.55), Color("333333"), 2.0)
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.5, s * 0.55), Vector2(s * 1.0, s * 0.5)), Pal.PAPER, 2.0)
		"potted_rose":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-s * 0.3, 0), Vector2(s * 0.6, s * 0.55)), Color("B5653D"), 3.0)
			ci.draw_line(c, c + Vector2(0, -s * 0.5), Color("4E7A45"), 2.0)
			ci.draw_circle(c + Vector2(0, -s * 0.55), s * 0.2, Pal.ROSE)
		"toy_bus":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.65, s * 0.3), Vector2(s * 1.3, s * 0.55)), Color("D9A441"), 4.0)
			for k in 3:
				Draw.rounded_rect(ci, Rect2(c + Vector2(-s * 0.5 + float(k) * s * 0.35, -s * 0.2), Vector2(s * 0.25, s * 0.18)), Color("BFE0F0"), 1.0)
			for sx in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(sx * s * 0.4, s * 0.27), s * 0.12, Color("2B2B2B"))
		"photo_frame":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.45, s * 0.55), Vector2(s * 0.9, s * 1.1)), Color("8A6A3A"), 3.0)
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.35, s * 0.45), Vector2(s * 0.7, s * 0.9)), Color("D9C4A0"), 2.0)
			ci.draw_circle(c + Vector2(-s * 0.1, -s * 0.1), s * 0.1, Color("8C6A4A"))
			ci.draw_circle(c + Vector2(s * 0.12, -s * 0.08), s * 0.1, Color("8C6A4A"))
