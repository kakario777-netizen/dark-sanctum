extends Node2D
## Chests, barrels, crates, bones, shrines, wells — redraws when used.

var o: Dictionary
var light: PointLight2D
var _used := false

func _process(_dt: float) -> void:
	if o.used != _used:
		_used = o.used
		if light and _used: light.queue_free(); light = null
		queue_redraw()
	if o.k == "shrine" and not o.used: queue_redraw()

func _draw() -> void:
	var Dg: Dictionary = AS.A.tiles.dungeon; var Gs: Dictionary = AS.A.tiles.grass
	var off := Vector2(0, 14) if (o.k == "shrine" or o.k == "well") else Vector2.ZERO
	match o.k:
		"chest": AS.draw_tile(self, Dg, 160 if o.used else 144, off)
		"gchest": AS.draw_tile(self, Dg, 289 if o.used else 288, off, .8)
		"barrel":
			if not o.used: AS.draw_tile(self, Dg, 146, off)
		"crate": AS.draw_tile(self, Gs, 97 if o.used else 96, off, .8)
		"bones": AS.draw_tile(self, Dg, 179 if o.used else 182, off)
		"shrine":
			AS.draw_tile(self, Dg, 56 if o.used else 60, off, .7)
			if not o.used:
				var a := .25 + .15*sin(G.time*3)
				draw_set_transform(off, 0, Vector2(1, .5))
				draw_circle(Vector2.ZERO, 46, Color(.69, .5, 1, a*.6))
				draw_set_transform(Vector2.ZERO)
		"well": AS.draw_tile(self, Dg, 264 if o.used else 265, off, .45)
		"corpse":
			if o.used: return
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 22, Color(.35, 0, 0, .55)); draw_set_transform(Vector2.ZERO)
			AS.draw_tile(self, Dg, 182, Vector2.ZERO)
			draw_string(ThemeDB.fallback_font, Vector2(-60, -34), "내 시체", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color("#ff9a8a"))
