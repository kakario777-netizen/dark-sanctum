extends Node2D
## Additive, unshaded effects layer: Flare power animations, weapon arcs, fire bolts, glows.

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	var pl: Dictionary = G.pl
	for f in G.fx:
		if f.k == "arc": _arc(f); continue
		if _draw_art_fx(f): continue
		var S: Dictionary = AS.A.fx[f.k]; var a: Dictionary = S.a.power
		var wx: float = pl.x if f.follow else f.x; var wy: float = pl.y if f.follow else f.y
		var idx: int = mini(a.n - 1, int(floor(f.t / (a.d/1000.0) * a.n))) if a.t == "play_once" else AS.aframe(a, f.t)
		var fade := minf(1, (f.dur - f.t)/.15)
		AS.draw_spr(self, S, "power", int(f.dir), idx, D.iso(wx, wy) + Vector2(0, -f.up), f.sc, Color(1, 1, 1, f.al*fade))
	for p in G.area.get("proj", []):
		if p.kind == "water":                                 # 물방울: 꼬리를 끄는 푸른 알
			var w := (D.iso(p.x, p.y) + Vector2(0, -16)).round(); var v := D.iso(p.vx, p.vy).normalized()
			for i in 5: draw_circle(w - v * i * 7.0, 8.0 - i * 1.4, Color(.25, .7, .9, .5 - i * .09))
			draw_circle(w, 5, Color(.7, .95, 1, .9)); draw_circle(w, 30, Color(.2, .55, .8, .1)); continue
		if p.kind == "rock" or p.kind == "shard": continue      # parts.gd 가 그림
		if p.kind == "voice":                                 # 목소리: 물결처럼 번지는 고리 세 겹
			var w2 := D.iso(p.x, p.y) + Vector2(0, -20); var an := D.iso(p.vx, p.vy).angle()
			for i in 3: draw_arc(w2 - Vector2.from_angle(an) * i * 9.0, 15.0 - i * 3.5, an - 1.1, an + 1.1, 10, Color(.95, .84, 1.0, .95 - i * .26), 3.75)
			draw_circle(w2, 34, Color(.75, .5, 1, .1)); continue
		if p.kind != "fire" or p.get("own") == "merc": continue
		var q := D.iso(p.x, p.y) + Vector2(0, -16)
		var S: Dictionary = AS.A.fx.fireball
		AS.draw_spr(self, S, "power", D.dir_of(p.vx, p.vy), AS.aframe(S.a.power, G.time), q + Vector2(0, 6), .8)
		draw_circle(q, 40, Color(1, .47, .16, .12))

func _arc(f: Dictionary) -> void:
	var pl: Dictionary = G.pl
	var k: float = f.t / f.dur
	var c := D.iso(pl.x, pl.y) + Vector2(0, -18)
	var rx: float = f.r * 32 * (.7 + k*.4); var ry := rx * .5
	var head: float = f.a0 + f.span * f.turns * k
	var col: Color = f.col
	for i in 30:
		var a1 := head - i*.075; var a2 := a1 - .09
		var al := (1 - i/30.0) * (1 - k*.6)
		var cc := Color(col.r, col.g - i*3/255.0, col.b - i*3/255.0, al)
		var w: float = f.w * (1 - i/34.0)
		var pts := PackedVector2Array()
		for s in 4:
			var a := lerpf(a2, a1, s/3.0)
			pts.append(c + Vector2(cos(a)*rx, sin(a)*ry))
		draw_polyline(pts, cc, w)
	var hp := PackedVector2Array()
	for s in 8:
		var a := lerpf(head - .5, head, s/7.0)
		hp.append(c + Vector2(cos(a)*rx, sin(a)*ry))
	draw_polyline(hp, Color(1, .98, .92, .9*(1-k)), f.w*.35)


## 2D 효과 그림 자리 (가로 한 줄 프레임 묶음). 지금 효과 종류 → 기획의 효과 묶음
const FXMAP := {"blast": "fx_impact", "quake": "fx_impact", "cleave": "fx_slash", "dark_mist": "fx_shout", "runes_orange": "fx_shout",
	"heal": "fx_aura", "spark_orange": "fx_hit", "spark_red": "fx_hit", "sparkle": "fx_sparkle", "thunderstrike": "fx_lightning",
	"fireball": "fx_fire", "plasmaball": "fx_lightning"}
func _draw_art_fx(f: Dictionary) -> bool:
	var id: String = FXMAP.get(f.k, "fx_" + f.k)
	if not Art.has(id): return false
	var pl: Dictionary = G.pl
	var wx: float = pl.x if f.follow else f.x; var wy: float = pl.y if f.follow else f.y
	var n := Art.frames(id)
	var i := mini(n - 1, int(f.t / maxf(.01, f.dur) * n))
	var sz := 150.0 * float(f.sc)
	var c := D.iso(wx, wy) + Vector2(0, -f.up - sz * .3)
	Art.draw(self, id, Rect2(c - Vector2(sz, sz) / 2, Vector2(sz, sz)), Color(1, 1, 1, f.al * minf(1, (f.dur - f.t) / .15)), i)
	return true
