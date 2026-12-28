extends Node2D
## Town NPCs, stash chest, campfire, waypoint stones.

var n: Dictionary
var light: PointLight2D
const NPC_DIR := {"merchant":6,"healer":6,"gambler":7,"elder":6,"captain":7,"smith":5,"caravan":5,"wp":0}
const SPR := {"gambler":"merchant","magic":"elder","potion":"healer","dye":"healer","water":"captain","ferry":"caravan"}

func _process(_dt: float) -> void:
	position = Vector2((n.x - n.y) * D.IW, (n.x + n.y) * D.IH) if n.has("hx") else position
	queue_redraw()
	if light: light.energy = .5 + .06*sin(G.time*7)

const PIGS := ["px_m_pigs", "px_m_pigh", "px_m_pigi"]
func _draw() -> void:
	if n.k == "pig":
		var a: String = PIGS[G.pig_stage()]; var sh: float = [14.0, 20.0, 30.0][G.pig_stage()]; var d := Art.dir8(n.get("fx", 1.0), n.get("fy", 1.0)); texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_set_transform(Vector2(3, -4), 0, Vector2(1, .4)); draw_circle(Vector2.ZERO, sh, Color(0, 0, 0, .42)); draw_set_transform(Vector2.ZERO)
		var et: float = G.time - float(n.get("eatT", -9.0))
		if et < .9 and Art.has(a + "_attack"): Art.draw_px(self, a + "_attack", d, mini(Art.frames(a + "_attack") - 1, int(et / .9 * Art.frames(a + "_attack"))), 80.0)
		elif n.has("mvT") and G.time - n.mvT < .15 and Art.has(a + "_walk"): Art.draw_px(self, a + "_walk", d, int(G.time * (13.0 if n.get("chase", false) else 8.0)), 80.0)
		else: Art.draw_px_idle(self, a, d, 80.0, Color.WHITE, 2.0, .7)
		return
	var pn := ("px_npc_" if int(n.get("act", 1)) == 1 or n.k == "caravan" else "px_npc%d_" % int(n.act)) + str(n.k)
	if Art.has(pn):          # 도트 8방향
		draw_set_transform(Vector2(3, -4), 0, Vector2(1, .36)); draw_circle(Vector2.ZERO, 17, Color(0, 0, 0, .42)); draw_set_transform(Vector2.ZERO)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var wk: bool = n.has("mvT") and G.time - n.mvT < .2
		var d8 := Art.dir8(n.get("fx", 1.0), n.get("fy", 1.0))
		if wk and Art.has(pn + "_walk"): Art.draw_px(self, pn + "_walk", d8, int(G.time * 8.0), 80.0)
		else: Art.draw_px_idle(self, pn, d8, 80.0, Color.WHITE, float(hash(n.k) % 7), .7)
		return
	var on := {"stash": "obj_stash", "wp": "obj_wp", "fire": "obj_fire"}.get(n.k, "") as String
	if on != "" and int(n.get("act", 1)) == 1 and Art.has(on):
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; var fr := int(G.time * 9) % Art.frames(on); var tx := Art.frame(on, fr)
		if n.k != "wp": draw_set_transform(Vector2(6, -2), 0, Vector2(1, .38)); draw_circle(Vector2.ZERO, tx.get_width() * .62, Color(0, 0, 0, .36)); draw_set_transform(Vector2.ZERO)
		Art.draw_feet(self, on, Vector2(0, tx.get_height() * 1.25 * (.5 if n.k == "wp" else .28)), tx.get_height() * 1.25, Color.WHITE, fr)
		if n.k == "fire" and randf() < .3: G.parts.append({"x":n.x+D.R(-.2,.2),"y":n.y+D.R(-.2,.2),"vx":D.R(-.3,.3),"vy":-D.R(.3,.8),"t":0.0,"life":1.0,"col":Color("#ffb867"),"sz":2.0})
		return
	var nid := ("npc2_" if int(n.get("act", 1)) == 2 else "npc_") + str(n.k)
	if Art.has(nid):
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 15, Color(0, 0, 0, .45)); draw_set_transform(Vector2.ZERO)
		var dir := 0
		if n.has("fx"): dir = Art.dir4(n.fx, n.fy)
		var st := {"ph": float(hash(n.k) % 7)}
		if n.has("mvT") and G.time - n.mvT < .2: st.walk = G.time * 8
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; Art.draw_unit(self, nid, dir, 80.0, st); return
	var Gs: Dictionary = AS.A.tiles.grass
	if n.k == "stash":
		AS.draw_tile(self, Gs, 76, Vector2.ZERO); return
	if n.k == "fountain":
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5))
		draw_circle(Vector2.ZERO, 44, Color(.55, .5, .4)); draw_circle(Vector2.ZERO, 38, Color(.18, .4, .65))
		draw_arc(Vector2.ZERO, 26 + 3 * sin(G.time * 2), 0, TAU, 32, Color(.6, .85, 1, .5), 2.0)
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(-5, -34, 10, 34), Color(.62, .56, .46)); draw_circle(Vector2(0, -36), 8, Color(.7, .64, .52))
		return
	if n.k == "fire":
		AS.draw_tile(self, Gs, 102, Vector2.ZERO)
		for i in 6:
			var t := G.time*3 + i
			var c := Color(1, .78, .43, .9) if i % 2 else Color(.94, .47, .16, .9)
			draw_colored_polygon(PackedVector2Array([Vector2(-10+i*4, -4), Vector2(-8+i*4+sin(t)*3, -26-sin(t*1.7)*8), Vector2(-6+i*4, -4)]), c)
		if randf() < .3:
			G.parts.append({"x":n.x+D.R(-.2,.2),"y":n.y+D.R(-.2,.2),"vx":D.R(-.3,.3),"vy":-D.R(.3,.8),"t":0.0,"life":1.0,"col":Color("#ffb867"),"sz":2.0})
		return
	var S = AS.A.spr.get(SPR.get(n.k, n.k))
	if S == null: return
	if n.k != "wp":
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 12, Color(0,0,0,.45)); draw_set_transform(Vector2.ZERO)
	AS.draw_spr(self, S, "stance", NPC_DIR.get(n.k, 6), AS.aframe(S.a.stance, G.time + n.x), Vector2.ZERO)
	if n.k == "wp":
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 26, Color(.35, .55, 1, .12 + .06*sin(G.time*3))); draw_set_transform(Vector2.ZERO)
	if n.k == "smith": AS.draw_tile(self, Gs, 103, Vector2(30, 14), .9)
