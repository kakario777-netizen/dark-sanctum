extends Node2D
## Hired archer (Flare female layered sprite).

var world
const LAYERS := preload("res://scripts/heroview.gd").LAYERS

static func merc_parts(eq: Dictionary) -> Dictionary:
	var ar: String = eq.armor.b if eq.has("armor") else ""; var hm: String = eq.helm.b if eq.has("helm") else ""
	return {"head": {"hood":"leather_hood","helm":"chain_coif","horn":"plate_helm"}.get(hm, "head_long"),
		"chest": {"chain":"chain_cuirass","plate":"plate_cuirass","quilt":"default_chest"}.get(ar, "leather_chest"),
		"legs":"leather_pants","feet":"leather_boots","hands":"default_hands","main":"shortbow","off":""}

func _process(_dt: float) -> void:
	var M: Dictionary = G.merc
	visible = not M.is_empty() and not M.dead
	if visible: position = D.iso(M.x, M.y); queue_redraw()

func _draw() -> void:
	var M: Dictionary = G.merc
	if M.is_empty(): return
	if Art.has("px_m_merc") and not M.get("melee", false):          # 도트 8방향 활잡이
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_set_transform(Vector2(3, -4), 0, Vector2(1, .36)); draw_circle(Vector2.ZERO, 16, Color(0, 0, 0, .42)); draw_set_transform(Vector2.ZERO)
		var sw := float(M.get("swing", 0.0)); var d8 := Art.dir8(M.fx, M.fy); var tc := Color(1.6, 1.1, 1.1) if M.hitT > 0 else Color.WHITE
		if sw > 0 and Art.has("px_m_merc_attack"): Art.draw_px(self, "px_m_merc_attack", d8, int(clampf(1.0 - sw / .45, 0, .999) * Art.frames("px_m_merc_attack")), 77.0, tc)
		elif G.time - float(M.get("mvT", -9.0)) < .15 and Art.has("px_m_merc_walk"): Art.draw_px(self, "px_m_merc_walk", d8, int(G.time * 11.0), 77.0, tc)
		else: Art.draw_px_idle(self, "px_m_merc", d8, 77.0, tc, 1.3, .7)
		draw_set_transform(Vector2.ZERO); return
	if Art.has("merc_rogue"):
		var st := {"ph": 1.3}
		if M.get("dead", false): st.dead = 1.0
		elif G.time - float(M.get("mvT", -9.0)) < .15: st.walk = G.time * 9
		var id := "merc_rogue_atk1" if float(M.get("swing", 0.0)) > 0 and Art.has("merc_rogue_atk1") else "merc_rogue"
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 14, Color(0, 0, 0, .45)); draw_set_transform(Vector2.ZERO)
		Art.draw_unit(self, id, Art.dir4(M.fx, M.fy), 96.0, st); return
	var parts := merc_parts(G.P.merc.eq if G.P.merc != null else {})
	var A0: Dictionary = AS.A.heroF.leather_chest.a
	var dir := D.dir_of(M.fx, M.fy)
	var an := "stance"; var idx := AS.aframe(A0.stance, G.time + 1.3)
	if M.swing > 0: an = "shoot"; idx = mini(A0.shoot.n - 1, int(floor((1 - M.swing/.45) * A0.shoot.n)))
	elif G.time - M.mvT < .15: an = "run"; idx = AS.aframe(A0.run, G.time)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 12, Color(0,0,0,.45)); draw_set_transform(Vector2.ZERO)
	for L in LAYERS[dir]:
		var k: String = parts[L]
		if k == "": continue
		AS.draw_spr(self, AS.A.heroF[k], an, dir, idx, Vector2.ZERO, 1.0, Color(1, .6, .6) if M.hitT > 0 else Color.WHITE)
