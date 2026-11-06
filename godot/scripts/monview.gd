extends Node2D
## Monster sprite view (8-dir Flare atlases) with rank aura, hit flash, death fade and HP sliver.

var m: Dictionary
var world
var ddir := -1

func _process(_dt: float) -> void:
	position = D.iso(m.x, m.y) + (Vector2(0, -8) if m.dead else Vector2.ZERO)
	visible = Vector2(m.x - G.cam.x, m.y - G.cam.y).length() < 32
	if visible: queue_redraw()

func _draw() -> void:
	var S: Dictionary = AS.A.spr[m.type]
	var dir := D.dir_of(m.fx, m.fy)
	var sc: float = 1.5 if m.type == "boss" else (1.25 if m.rank == 3 and m.type != "brute" else (1.08 if m.rank else 1.0))
	var base := Vector2(0, 8) if m.dead else Vector2.ZERO
	if m.dead:
		var a = S.a.get("die")
		if a == null: return
		if ddir < 0: ddir = dir
		AS.draw_spr(self, S, "die", ddir, AS.aframe(a, m.deadT), base, sc, Color(m.get("tint", Color.WHITE), clampf((118 - m.deadT)/3.0, 0, 1)))   # 시체는 남음
		return
	var shr := 13 * sc * (2.2 if m.type == "boss" else (1.5 if m.type == "brute" else 1.0))
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, shr, Color(0,0,0,.45))
	if m.rank:
		var rc: Color = [Color(0,0,0,0), Color(.35,.42,1,.28), Color(.81,.65,.4,.28), Color(1,.42,.16,.3)][m.rank]
		draw_circle(Vector2.ZERO, 22*sc, rc)
	draw_set_transform(Vector2.ZERO)
	var an := "stance"; var idx := 0
	var k: String = m.t.kind
	var sw := "shoot" if k == "archer" else ("cast" if k == "caster" else "swing")
	if m.swing > 0 and S.a.has(sw):
		an = sw; idx = mini(S.a[sw].n - 1, int(floor((1 - m.swing/.45) * S.a[sw].n)))
	elif m.hitT > 0 and S.a.has("hit"): an = "hit"
	elif G.time - m.mvT < .15 and S.a.has("run"): an = "run"; idx = AS.aframe(S.a.run, G.time + m.walk*.1)
	else: idx = AS.aframe(S.a.stance, G.time + m.hx)
	var L: Array = world.light_at(m.x, m.y, false)
	var dv: Vector2 = L[0]; var ln: float = L[1]
	var d := -dv.y * ln * .55
	if absf(d) < .16: d = -.16 if d < 0 else .16
	if G.cfg.get("shadow", 1):
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-dv.x*ln, d), Vector2.ZERO))
		AS.draw_spr(self, S, an, dir, idx, Vector2.ZERO, sc, Color(0, 0, 0, .34))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	AS.draw_spr(self, S, an, dir, idx, Vector2.ZERO, sc, m.get("tint", Color.WHITE))
	if m.get("stun", 0.0) > 0: draw_arc(Vector2(0, -58), 9, 0, TAU, 12, Color(1, .9, .4, .8), 2.0)
	if L[2] > .08: AS.draw_spr(self, S, an, dir, idx, Vector2.ZERO, sc, Color(1, .55, .27, L[2]*.13))
	if m.hitT > 0: AS.draw_spr(self, S, an, dir, idx, Vector2.ZERO, sc, Color(1, .5, .5, .45))
	if m.hp < m.maxhp and not m.rank:
		draw_rect(Rect2(-14, -62, 28, 3), Color(0,0,0,.7))
		draw_rect(Rect2(-14, -62, 28 * maxf(0, m.hp/m.maxhp), 3), Color("#b8262c"))
