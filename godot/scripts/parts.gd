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
		if p.kind != "arrow" and p.get("own") != "merc" or p.get("wait", 0.0) > 0: continue
		var q := D.iso(p.x, p.y) + Vector2(0, -26 if p.get("own") == "pl" else -16)      # 주인공 것은 손 높이에서
		var v := Vector2((p.vx-p.vy)*32, (p.vx+p.vy)*16).normalized()
		var ac: Color = {"fire": Color("#ffa040"), "cold": Color("#9ad8ff")}.get(p.kind, Color("#d8ccb0"))
		var lk: String = p.get("look", "")
		if lk in ["jave", "ajav"]:                            # 투창: 긴 자루에 쇠 촉
			draw_line(q - v*30, q + v*20, Color("#2a1a12"), 5.0); draw_line(q - v*29, q + v*18, Color("#8a5a34"), 2.5)
			draw_colored_polygon(PackedVector2Array([q + v*32, q + v*19 + v.orthogonal()*4.5, q + v*16, q + v*19 - v.orthogonal()*4.5]), Color("#c8d0d8")); continue
		if lk in ["taxe", "tkni"]:                            # 던지는 도끼·칼: 빙글빙글 돌며 날아감
			var t := Art.tex("item_throw_axe" if lk == "taxe" else "item_throw_knife")
			if t != null:
				texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				var sz := t.get_size() * (34.0 / t.get_size().y); draw_set_transform(q, G.time * 22.0); draw_texture_rect(t, Rect2(-sz / 2, sz), false); draw_set_transform(Vector2.ZERO); continue
		if p.kind != "arrow": draw_circle(q + v*4, 5, Color(ac, .45))
		draw_line(q - v*14, q + v*6, ac, 2.0)
