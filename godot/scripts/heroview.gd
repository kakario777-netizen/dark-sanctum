extends Node2D
## Layered paper-doll hero (equipment changes the visible armour pieces) with projected shadow + rim light.

var world
const LAYERS := [["main","feet","legs","hands","chest","off","head"],["main","feet","legs","hands","chest","off","head"],["main","feet","legs","hands","chest","off","head"],
	["feet","legs","hands","chest","off","head","main"],["feet","legs","hands","chest","off","head","main"],["feet","legs","hands","chest","off","head","main"],
	["feet","legs","hands","main","chest","head","off"],["main","feet","legs","hands","chest","head","off"]]

static func hero_parts(eq: Dictionary) -> Dictionary:
	var g := func(s: String): return eq[s].b if eq.has(s) else ""
	var ar: String = g.call("armor"); var hm: String = g.call("helm"); var bt: String = g.call("boots"); var gl: String = g.call("gloves"); var w: String = g.call("weapon"); var s: String = g.call("shield")
	return {
		"head": {"hood":"leather_hood","helm":"chain_coif","horn":"plate_helm"}.get(hm, "head_short"),
		"chest": {"quilt":"cloth_shirt","leather":"leather_chest","chain":"chain_cuirass","plate":"plate_cuirass"}.get(ar, "default_chest"),
		"legs": {"quilt":"cloth_pants","leather":"leather_pants","chain":"chain_greaves","plate":"plate_greaves"}.get(ar, "default_legs"),
		"feet": ("plate_boots" if ar == "plate" else "chain_boots") if bt == "cboots" else ("leather_boots" if bt == "lboots" else "default_feet"),
		"hands": ("plate_gauntlets" if ar == "plate" else "chain_gloves") if gl == "cgloves" else ("leather_gloves" if gl == "lgloves" else "default_hands"),
		"main": {"dagger":"dagger","sword":"shortsword","axe":"hand_axe","broad":"longsword","hammer":"war_hammer","great":"greatsword"}.get(w, ""),
		"off": {"buckler":"buckler","round":"shield","tower":"kite_shield"}.get(s, ""),
	}

func _process(_dt: float) -> void:
	position = D.iso(G.pl.x, G.pl.y)
	queue_redraw()

func anim() -> Array:
	var pl: Dictionary = G.pl
	var a0: Dictionary = AS.A.hero.default_chest.a
	if pl.dead: return ["die", AS.aframe(a0.die, G.time - pl.deadAt)]
	if pl.spin > 0: return ["swing", int(floor((1 - pl.spin/.38) * 2 * a0.swing.n)) % int(a0.swing.n)]
	if pl.leap != null: return ["run", 3]
	if pl.castA > 0: return ["cast", mini(a0.cast.n - 1, int(floor((1 - pl.castA/.5) * a0.cast.n)))]
	if pl.swing > 0: return ["swing", mini(a0.swing.n - 1, int(floor((1 - pl.swing/pl.swingMax) * a0.swing.n)))]
	if pl.blockT > 0: return ["block", 0]
	if G.time - pl.mvT < .12: return ["run", AS.aframe(a0.run, G.time)]
	return ["stance", AS.aframe(a0.stance, G.time)]

func _layers(parts: Dictionary, an: String, dir: int, idx: int, p: Vector2, col: Color) -> void:
	for L in LAYERS[dir]:
		var key: String = parts[L]
		if key == "": continue
		AS.draw_spr(self, AS.A.hero[key], an, dir, idx, p, 1.0, col)

func _draw() -> void:
	var pl: Dictionary = G.pl
	var parts := hero_parts(G.P.eq)
	var lift := 0.0
	if pl.leap != null: lift = sin(pl.leap.t / pl.leap.dur * PI) * 30
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 14, Color(0,0,0,.45)); draw_set_transform(Vector2.ZERO)
	if not pl.get("buffs", {}).is_empty():
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5))
		var bi := 0
		for k in pl.buffs:
			var c: Color = {"shout": Color(1, .72, .4), "bo": Color(1, .85, .3), "bc": Color(.6, .8, 1), "frenzy": Color(1, .4, .4), "berserk": Color(.8, .4, 1), "conc": Color(.9, .9, .9)}.get(k, Color.WHITE)
			c.a = .35 + .15*sin(G.time*6 + bi)
			draw_arc(Vector2.ZERO, 22 + bi * 3, 0, TAU, 40, c, 2.0); bi += 1
		draw_set_transform(Vector2.ZERO)
	var dir := D.dir_of(pl.fx, pl.fy)
	if pl.spin > 0: dir = (dir + int(floor((1 - pl.spin/.38) * 16))) % 8
	var a := anim(); var an: String = a[0]; var idx: int = a[1]
	# projected silhouette shadow away from the nearest light
	var L: Array = world.light_at(pl.x, pl.y, true)
	var dv: Vector2 = L[0]; var ln: float = L[1]
	var d := -dv.y * ln * .55
	if absf(d) < .16: d = -.16 if d < 0 else .16
	if G.cfg.get("shadow", 1):
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-dv.x*ln, d), Vector2.ZERO))
		_layers(parts, an, dir, idx, Vector2.ZERO, Color(0, 0, 0, .3))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var p := Vector2(0, -lift)
	_layers(parts, an, dir, idx, p, Color.WHITE)
	if L[2] > .08: _layers(parts, an, dir, idx, p, Color(1, .55, .27, L[2]*.13))
	if pl.hitT > 0: _layers(parts, an, dir, idx, p, Color(1, .4, .4, .35))
	if G.time - G.lvl_fx < 1.4:
		var k := (G.time - G.lvl_fx) / 1.4
		var w := 28 + k*12
		draw_rect(Rect2(-w/2, -160, w, 160), Color(1, .78, .47, .3*(1-k)))
