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
		if p.kind == "rock" or p.kind == "shard":              # 가람의 돌덩이(구르며 낮게 튐)·깨진 유리 조각
			var rk: bool = p.kind == "rock"; var w3 := (D.iso(p.x, p.y) + Vector2(0, -10 - (absf(sin(p.life * 9.0)) * 12 if rk else 6.0))).round(); var tu: float = p.life * (7.0 if rk else 14.0); var rr := 9.0 if rk else 6.0; var pt := PackedVector2Array()
			for i in (7 if rk else 3): pt.append(w3 + Vector2.from_angle(tu + i * TAU / (7 if rk else 3)) * rr * (.8 + .25 * (i % 2)))
			if rk: draw_set_transform(D.iso(p.x, p.y), 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 8, Color(0, 0, 0, .3)); draw_set_transform(Vector2.ZERO)
			draw_colored_polygon(pt, Color("#8d8a86") if rk else Color("#8fd8b8")); pt.append(pt[0]); draw_polyline(pt, Color("#1c1a1a") if rk else Color("#1d4a3c"), 2.0)
			if rk: draw_circle(w3 + Vector2(-2, -3), 3, Color("#c4c6c8"))
			continue
		if p.kind != "arrow" and p.get("own") != "merc" or p.get("wait", 0.0) > 0: continue
		var up := lerpf(p.h0, 22.0, minf(1.0, p.age / p.trip)) if p.has("h0") else 16.0      # 주인공 것은 손 높이에서 떠나 적의 몸통 높이로
		var q := D.iso(p.x, p.y) + Vector2(0, -up)
		var v := (Vector2((p.vx-p.vy)*32, (p.vx+p.vy)*16) + (Vector2(0, (p.h0 - 22.0) / p.trip) if p.has("h0") and p.age < p.trip else Vector2.ZERO)).normalized()
		var ac: Color = {"fire": Color("#ffa040"), "cold": Color("#9ad8ff")}.get(p.kind, Color("#d8ccb0"))
		var lk: String = p.get("look", "")
		if lk in ["jave", "ajav"]:                            # 투창: 긴 자루에 쇠 촉
			_stick(q, v, -26, 14, Color("#8a5a34"), 2); _stick(q, v, 15, 27, Color("#c8d0d8"), 4); _stick(q, v, 27, 31, Color("#eef2f6"), 2); continue
		if lk in ["taxe", "tkni"]:                            # 던지는 도끼·칼: 빙글빙글 돌며 날아감
			var t := Art.tex("item_throw_axe" if lk == "taxe" else "item_throw_knife")
			if t != null:
				texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				var sz := t.get_size() * (34.0 / t.get_size().y); draw_set_transform(q, G.time * 22.0); draw_texture_rect(t, Rect2(-sz / 2, sz), false); draw_set_transform(Vector2.ZERO); continue
		if p.kind != "arrow": draw_circle(q + v*4, 5, Color(ac, .45))
		if p.kind == "arrow": _stick(q, v, -15, 9, Color("#8a5a34"), 1); _stick(q, v, 9, 14, Color("#c8d0d8"), 2); continue
		draw_line(q - v*14, q + v*6, ac, 2.0)

## 화살·투창을 주인공 그림과 같은 도트 크기(1.25)로: 검은 테두리 → 속
const PX := 1.25
func _stick(q: Vector2, v: Vector2, a: float, b: float, c: Color, w: int) -> void:
	var o := v.orthogonal()
	for pass_ in 2:
		var t := a
		while t <= b:
			for k in w:
				var g := ((q + v * t + o * (k - (w - 1) * .5) * PX) / PX).round() * PX
				if pass_ == 0: draw_rect(Rect2(g - Vector2(PX, PX), Vector2(PX, PX) * 3), Color("#1a100c"))
				else: draw_rect(Rect2(g, Vector2(PX, PX)), c.lightened(.18) if k == 0 and w > 1 else c)
			t += PX * .8
