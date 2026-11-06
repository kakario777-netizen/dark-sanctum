extends Node2D
## Small sparks/dust/blood particles + projectiles (arrows are lit; fire bolts glow in fxview).

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	for p in G.parts:
		var c: Color = p.col; c.a *= 1 - p.t/p.life
		var q := D.iso(p.x, p.y) + Vector2(0, -14)
		draw_rect(Rect2(q.x - p.sz/2, q.y - p.sz/2, p.sz, p.sz), c)
	for p in G.area.get("proj", []):
		if p.kind != "arrow" and p.get("own") != "merc": continue
		var q := D.iso(p.x, p.y) + Vector2(0, -16)
		var v := Vector2((p.vx-p.vy)*32, (p.vx+p.vy)*16).normalized()
		var ac: Color = {"fire": Color("#ffa040"), "cold": Color("#9ad8ff")}.get(p.kind, Color("#d8ccb0"))
		if p.kind != "arrow": draw_circle(q + v*4, 5, Color(ac, .45))
		draw_line(q - v*14, q + v*6, ac, 2.0)
