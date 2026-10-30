extends Node2D
## Blood / bone splatter left on the floor.

const TS := 48.0
var _n := -1

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_set_transform_matrix(Transform2D(Vector2(32.0/TS, 16.0/TS), Vector2(-32.0/TS, 16.0/TS), Vector2.ZERO))
	for d in G.area.get("decals", []):
		var age: float = G.time - d.t
		if age > 40: continue
		var a := clampf(1.4 - age/30.0, 0, 1)
		var c := Color(.82, .78, .7, .7*a) if d.b else Color(.27, .02, .03, .75*a)
		var p := Vector2(d.x*TS, d.y*TS)
		draw_set_transform_matrix(Transform2D(Vector2(32.0/TS, 16.0/TS), Vector2(-32.0/TS, 16.0/TS), Vector2.ZERO) * Transform2D(d.rot, Vector2(1, .7), 0, p))
		draw_circle(Vector2.ZERO, d.r*TS, c)
		if not d.b: draw_circle(Vector2(d.r*TS, 0), d.r*TS*.3, c)
