class_name Pal
extends RefCounted
## Lost & Found palette. The four blueprint tokens are COCOA, LINEN, SAGE and
## CREAM; everything else is derived from them. A clue that fits shows a tick
## and one that doesn't a cross - shapes, never colour alone.

const COCOA := Color("54463F")
const LINEN := Color("DEC2A2")
const SAGE := Color("8DAB9F")
const CREAM := Color("F3E8D8")

const INK := Color("3A2F2A")          # text: on cream it is well over 4.5:1
const INK_SOFT := Color("6A5B52")
const COCOA_DEEP := Color("3E332D")
const COCOA_PALE := Color("8A766B")
const LINEN_DEEP := Color("C9A986")
const LINEN_PALE := Color("EBD9C2")
const SAGE_DEEP := Color("4F7466")    # white on this is 5.2:1
const SAGE_PALE := Color("C3D6CE")
const CREAM_DEEP := Color("E6D7C1")
const PAPER := Color("FBF6EE")
const ROSE := Color("C76B5A")        # a clue that doesn't fit, a wrong guess
const GOLD := Color("D9A441")        # stars
const WOOD := Color("A0714F")
const WOOD_DEEP := Color("7C5338")
const WHITE := Color("FFFFFF")


static func ui() -> Dictionary:
	return {
		"bg": CREAM,
		"surface": PAPER,
		"surface_alt": LINEN_PALE,
		"primary": SAGE_DEEP,
		"on_primary": WHITE,
		"accent": COCOA,
		"on_accent": CREAM,
		"text": INK,
		"text_dim": INK_SOFT,
		"danger": ROSE,
		"success": SAGE_DEEP,
		"outline": Color(0, 0, 0, 0.12),
	}
