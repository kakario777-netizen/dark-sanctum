extends Node2D
## 지역 분위기: 화면 하나에 노드 하나로만 그림. 서리 = 눈발, 묘역 = 보랏빛 안개, 숲 = 내려앉는 재, 늪 = 초록 안개, 언덕·고개 = 흙바람, 불타는 마을 = 솟는 불티
var world
var base := Color.WHITE       # 원래 지역 빛
## 지역: [빛 곱하기, 날림(1 눈 2 재 3 불티 4 흙바람), 안개 색]
const Z := {164: [Color(1.16, 1.2, 1.34), 1, null], 165: [Color(1.18, 1.26, 1.42), 1, Color(.8, .86, .96, .03)], 166: [Color(1.16, 1.24, 1.38), 1, null], 167: [Color(1.12, 1.24, 1.44), 1, Color(.7, .82, .96, .024)], 168: [Color(1.14, 1.2, 1.36), 1, null], 169: [Color(1.1, 1.24, 1.48), 1, null], 170: [Color(1.18, 1.26, 1.44), 1, Color(.82, .88, .98, .036)], 171: [Color(1.16, 1.22, 1.38), 1, null], 172: [Color(1.26, 1.22, 1.28), 1, null], 103: [Color(1.42, 1.28, 1.2), 2, null], 104: [Color(1.36, 1.26, 1.22), 2, null], 105: [Color(1.22, 1.24, 1.34), 2, Color(.6, .6, .64, .034)], 140: [Color(1.22, 1.36, 1.34), 2, Color(.36, .56, .48, .02)], 141: [Color(1.34, 1.26, 1.18), 4, null], 106: [Color(1.34, 1.2, 1.16), 2, Color(.4, .36, .36, .026)], 107: [Color(1.4, 1.18, 1.08), 3, Color(.5, .3, .22, .022)], 142: [Color(1.42, 1.18, 1.06), 3, null], 108: [Color(1.38, 1.2, 1.12), 3, null], 75: [Color(1.04, 1.14, 1.3), 5, null], 76: [Color(1.08, 1.24, 1.22), 5, Color(.5, .64, .58, .028)], 77: [Color(1.06, 1.2, 1.24), 5, Color(.5, .62, .6, .036)], 78: [Color(1.12, 1.26, 1.18), 5, Color(.5, .64, .54, .024)], 79: [Color(1.08, 1.2, 1.32), 5, null], 80: [Color(1.1, 1.2, 1.32), 5, null], 81: [Color(1.08, 1.18, 1.34), 5, null], 82: [Color(1.06, 1.18, 1.38), 5, Color(.55, .64, .72, .03)], 83: [Color(1.0, 1.12, 1.36), 5, Color(.5, .56, .7, .034)],
	46: [Color(1.38, 1.24, 1.3), 4, Color(.66, .42, .3, .026)], 40: [Color(1.16, 1.16, 1.24), 0, null], 41: [Color(1.4, 1.36, 1.4), 4, null], 42: [Color(1.42, 1.34, 1.36), 4, null], 43: [Color(1.36, 1.36, 1.44), 4, null], 44: [Color(1.3, 1.26, 1.36), 4, Color(.7, .56, .38, .03)], 45: [Color(1.22, 1.16, 1.36), 0, Color(.5, .5, .38, .03)],
	26: [Color(1.2, 1.22, 1.28), 0, Color(.6, .64, .7, .03)], 27: [Color(1.24, 1.28, 1.4), 0, Color(.6, .66, .74, .034)], 32: [Color(1.02, 1.1, 1.26), 0, null], 3: [Color(.98, 1.06, 1.2), 1, null], 17: [Color(.78, .78, 1.0), 0, Color(.62, .6, .78, .028)], 4: [Color(1.14, 1.14, 1.1), 4, null], 5: [Color(1.14, 1.1, 1.16), 2, null], 6: [Color(1.06, 1.2, 1.1), 0, Color(.5, .66, .52, .034)],
	7: [Color(1.12, 1.14, 1.18), 4, null], 38: [Color(1.2, 1.0, .88), 3, Color(.5, .3, .24, .022)], 9: [Color(.86, .98, 1.18), 0, null], 13: [Color(.86, .98, 1.18), 0, null]}
var k := {}
var P: Array = []
var t := 0.0
var night := 0.0
func _ready() -> void:
	z_index = 900; z_as_relative = false
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; material = m
	for i in 110: P.append(Vector3(randf(), randf(), randf_range(.4, 1.0)))
	k[G.zone_now()] = 1.0
func _snow(z: int) -> bool: return (z >= 103 and z <= 108 or z >= 140 and z <= 142) and int(G.P.q.get("mujin", 0)) >= 2      # 무진이 쓰러진 뒤: 재 대신 눈
func _dawn(z: int) -> bool: return z >= 164 and z <= 172 and int(G.P.q.get("oven", 0)) >= 2      # 첫 화로에 다시 불이 켜진 뒤: 눈이 그치고 아침
func _dry(z: int) -> bool: return z >= 75 and z <= 83 and int(G.P.q.get("gaon", 0)) >= 2      # 가온이 쓰러진 뒤: 비 그침
func _process(dt: float) -> void:
	var z: int = G.zone_now(); t += dt; var c := base; var any := false
	if Z.has(z) and not k.has(z): k[z] = 0.0
	for q in k.keys():
		k[q] = move_toward(k[q], 1.0 if z == q else 0.0, dt * .7)
		if k[q] <= .01 and q != z: k.erase(q); continue
		if G.zone_now() in [40, 41, 42, 43, 44, 45] and int(G.P.q.get("sun", 0)) == 1: night = move_toward(night, 1.0, dt * .4)      # 해가 꺼진 동안
		else: night = move_toward(night, 0.0, dt * .3)
		if Z.has(q): var u: Color = Color(1.16, 1.24, 1.42) if _snow(q) else Color(1.5, 1.36, 1.2) if _dawn(q) else Z[q][0] if not _dry(q) else Color(1.42, 1.36, 1.2); c = c.lerp(Color(base.r * u.r, base.g * u.g, base.b * u.b), k[q]); any = any or Z[q][1] or Z[q][2] != null
	c = Color(c.r * lerpf(1, .42, night), c.g * lerpf(1, .5, night), c.b * lerpf(1, .92, night))
	if world.modulate_node != null and not G.safe_gfx: world.modulate_node.color = c
	visible = any
	if any: queue_redraw()
func _draw() -> void:
	var inv := get_global_transform_with_canvas().affine_inverse() * get_viewport().get_visible_rect(); var s := inv.size
	for z in k:
		if not Z.has(z): continue
		var w: float = k[z]; var kind: int = Z[z][1] if not _snow(z) else 1; var fog = Z[z][2] if not _snow(z) else null
		if _dry(z) or _dawn(z): continue
		if fog != null:                                       # 안개: 옅고 납작한 띠가 천천히 흐름
			for i in 16:
				var q: Vector3 = P[i]; var r0 := 260.0 + 240 * q.z; var p := Vector2(q.x * (s.x + r0), q.y * s.y) + Vector2(14 * q.z * t, 0) - inv.position
				p = inv.position + Vector2(fposmod(p.x, s.x + r0) - r0 * .5, fposmod(p.y, s.y))
				for r in 3: draw_set_transform(p, 0, Vector2(1, .16)); draw_circle(Vector2.ZERO, r0 * (.5 - r * .12), Color(fog, fog.a * w))
			draw_set_transform(Vector2.ZERO)
		if kind == 0: continue
		if kind == 5:                                         # 비: 비스듬한 빗줄기와 바닥에 튀는 물
			for i in 110:
				var q: Vector3 = P[i]; var v := Vector2(-150, 620) * (.7 + .5 * q.z); var p := Vector2(q.x * s.x, q.y * s.y) + v * t - inv.position
				p = inv.position + Vector2(fposmod(p.x, s.x), fposmod(p.y, s.y)); draw_line(p, p + v.normalized() * (12 + 12 * q.z), Color(.72, .84, 1.0, .4 * q.z * w), 1.4)
				if i < 46:
					var u := fposmod(t * 1.7 + q.x * 7.0, 1.0); var c0 := floorf(t * 1.7 + q.x * 7.0); var e := Vector2(fposmod(sin(c0 * 12.9 + i * 78.2) * 43758.5, 1.0), fposmod(sin(c0 * 39.3 + i * 11.1) * 24634.6, 1.0)) * s + inv.position
					if u < .4: draw_set_transform(e, 0, Vector2(1, .5)); draw_arc(Vector2.ZERO, 2 + u * 14, 0, TAU, 8, Color(.7, .85, 1, .42 * (1 - u / .4) * w), 1.25); draw_set_transform(Vector2.ZERO)
			continue
		for i in [0, 110, 70, 64, 26][kind]:                   # 세계에 붙어 움직여 걸을 때 자연스럽게 흐름
			var q: Vector3 = P[i]; var v: Vector2 = [Vector2.ZERO, Vector2(-26 - 18 * q.z, 46 + 40 * q.z), Vector2(-14, 16 + 16 * q.z), Vector2(10 * q.z, -34 - 46 * q.z), Vector2(-90 - 70 * q.z, 10)][kind]
			var p := Vector2(q.x * s.x, q.y * s.y) + v * t + Vector2(sin(t * 1.3 + i) * (9 if kind != 3 else 16), 0) - inv.position * (.75 + .25 * q.z)
			p = inv.position + Vector2(fposmod(p.x, s.x), fposmod(p.y, s.y)); var z2 := 1.25 if q.z < .75 else 2.5
			var c: Color = [Color.WHITE, Color(1.7, 1.8, 1.9, .8 * q.z), Color(.62, .6, .6, .55 * q.z), Color(1.0, .45 + .3 * q.x, .12, (.55 + .45 * sin(t * 6 + i)) * q.z), Color(.78, .72, .6, .3 * q.z)][kind]; c.a *= w
			draw_rect(Rect2((p / 1.25).round() * 1.25, Vector2(z2 * (3 if kind == 4 else 1), z2 if kind != 4 else 1.25)), c)
