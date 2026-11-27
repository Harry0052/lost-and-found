class_name Portrait
extends RefCounted
## A resident's portrait: a head-and-shoulders sketch from their `look` -
## skin, hair colour and style, and extras (glasses, moustache, cap...).


static func draw(ci: CanvasItem, c: Vector2, r: float, look: Dictionary, mood: String = "calm") -> void:
	var skin := Color(str(look.get("skin", "E0B090")))
	var hair := Color(str(look.get("hair", "3A2A22")))
	var style := str(look.get("style", "short"))
	var extras: Array = look.get("extras", [])
	var shirt := skin.darkened(0.15).lerp(Pal.SAGE, 0.65)
	if extras.has("apron"):
		shirt = Color("F4F0E7")
	elif extras.has("cardigan"):
		shirt = Color("8A766B")
	elif extras.has("scarf"):
		shirt = Color("3E5C76")
	# shoulders
	Draw.ellipse(ci, c + Vector2(0, r * 0.95), Vector2(r * 0.8, r * 0.45), shirt, 24)
	# long hair behind the head
	if style in ["long", "ponytail"]:
		Draw.ellipse(ci, c + Vector2(0, r * 0.2), Vector2(r * 0.5, r * 0.62), hair, 20)
	ci.draw_rect(Rect2(c + Vector2(-r * 0.12, r * 0.25), Vector2(r * 0.24, r * 0.3)), skin)
	Draw.ellipse(ci, c, Vector2(r * 0.42, r * 0.48), skin, 24)
	# hair on top
	match style:
		"bun":
			Draw.ellipse(ci, c + Vector2(0, -r * 0.3), Vector2(r * 0.44, r * 0.24), hair, 18)
			ci.draw_circle(c + Vector2(0, -r * 0.6), r * 0.16, hair)
		"curly":
			for i in 7:
				var ang := PI + PI * float(i) / 6.0
				ci.draw_circle(c + Vector2(cos(ang) * r * 0.4, sin(ang) * r * 0.42 - r * 0.05), r * 0.15, hair)
		"pigtails":
			Draw.ellipse(ci, c + Vector2(0, -r * 0.3), Vector2(r * 0.44, r * 0.22), hair, 18)
			for sx in [-1.0, 1.0]:
				Draw.ellipse(ci, c + Vector2(sx * r * 0.5, r * 0.05), Vector2(r * 0.12, r * 0.22), hair, 12)
		"beanie":
			Draw.ellipse(ci, c + Vector2(0, -r * 0.3), Vector2(r * 0.46, r * 0.28), Color("C0503A"), 18)
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.47, -r * 0.24), Vector2(r * 0.94, r * 0.14)), Color("A03E2C"), 3.0)
		"messy":
			for i in 6:
				var ang := PI * 1.05 + PI * 0.9 * float(i) / 5.0
				Draw.triangle(ci, c + Vector2(cos(ang), sin(ang)) * r * 0.25, c + Vector2(cos(ang - 0.3), sin(ang - 0.3)) * r * 0.5, c + Vector2(cos(ang + 0.3), sin(ang + 0.3)) * r * 0.55, hair)
			Draw.ellipse(ci, c + Vector2(0, -r * 0.28), Vector2(r * 0.42, r * 0.2), hair, 16)
		"neat":
			Draw.ellipse(ci, c + Vector2(r * 0.04, -r * 0.3), Vector2(r * 0.42, r * 0.2), hair, 16)
		_:
			Draw.ellipse(ci, c + Vector2(0, -r * 0.3), Vector2(r * 0.43, r * 0.22), hair, 16)
	if extras.has("cap"):
		Draw.ellipse(ci, c + Vector2(0, -r * 0.33), Vector2(r * 0.46, r * 0.2), Pal.SAGE_DEEP, 16)
		Draw.ellipse(ci, c + Vector2(r * 0.25, -r * 0.22), Vector2(r * 0.3, r * 0.07), Pal.SAGE_DEEP.darkened(0.2), 12)
	if extras.has("bow"):
		Draw.triangle(ci, c + Vector2(r * 0.25, -r * 0.42), c + Vector2(r * 0.42, -r * 0.55), c + Vector2(r * 0.42, -r * 0.3), Pal.ROSE)
		Draw.triangle(ci, c + Vector2(r * 0.25, -r * 0.42), c + Vector2(r * 0.08, -r * 0.55), c + Vector2(r * 0.08, -r * 0.3), Pal.ROSE)
	# face
	var eye_y := c.y - r * 0.02
	for sx in [-1.0, 1.0]:
		var e := Vector2(c.x + sx * r * 0.16, eye_y)
		if mood == "happy":
			Draw.arc(ci, e + Vector2(0, r * 0.03), r * 0.06, PI * 1.1, PI * 1.9, Pal.INK, maxf(1.5, r * 0.04))
		else:
			ci.draw_circle(e, r * 0.045, Pal.INK)
	if extras.has("glasses"):
		for sx in [-1.0, 1.0]:
			Draw.ring(ci, Vector2(c.x + sx * r * 0.16, eye_y), r * 0.12, Pal.COCOA_DEEP, maxf(1.5, r * 0.035))
		ci.draw_line(Vector2(c.x - r * 0.04, eye_y), Vector2(c.x + r * 0.04, eye_y), Pal.COCOA_DEEP, maxf(1.5, r * 0.03))
	if extras.has("sunglasses"):
		for sx in [-1.0, 1.0]:
			Draw.rounded_rect(ci, Rect2(Vector2(c.x + sx * r * 0.16 - r * 0.12, eye_y - r * 0.07), Vector2(r * 0.24, r * 0.14)), Color("1F1F24"), r * 0.05)
	var mouth := c + Vector2(0, r * 0.22)
	if extras.has("mustache"):
		Draw.ellipse(ci, mouth + Vector2(-r * 0.09, -r * 0.05), Vector2(r * 0.1, r * 0.045), hair, 10)
		Draw.ellipse(ci, mouth + Vector2(r * 0.09, -r * 0.05), Vector2(r * 0.1, r * 0.045), hair, 10)
	if extras.has("beard"):
		Draw.ellipse(ci, c + Vector2(0, r * 0.3), Vector2(r * 0.34, r * 0.22), hair, 18)
	Draw.arc(ci, mouth - Vector2(0, r * 0.06), r * 0.12, PI * 0.2, PI * 0.8, Pal.INK, maxf(1.5, r * 0.035))
	if extras.has("pearls"):
		for i in 7:
			ci.draw_circle(c + Vector2(-r * 0.2 + float(i) * r * 0.066, r * 0.62 + absf(float(i) - 3.0) * -r * 0.02), r * 0.035, Pal.PAPER)
	if extras.has("lanyard"):
		ci.draw_line(c + Vector2(-r * 0.15, r * 0.55), c + Vector2(0, r * 0.95), Pal.ROSE, 2.0)
		ci.draw_line(c + Vector2(r * 0.15, r * 0.55), c + Vector2(0, r * 0.95), Pal.ROSE, 2.0)
