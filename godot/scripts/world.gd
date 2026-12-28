extends Node2D
## World view: builds floor chunks, y-sorted props/walls (streamed per chunk), actor views, lights and FX
## for the current area. Lives inside a SubViewport; main.gd re-projects the result with the 2.5D shader.

const CH := 16          # chunk size in tiles
const IW := 32.0
const IH := 16.0

var A: Dictionary
var TSd: Dictionary
var floor_layer: Node2D
var decal_node: Node2D
var ysort: Node2D
var fx_node: Node2D
var parts_node: Node2D
var modulate_node: CanvasModulate
var hero_view: Node2D
var hero_light: PointLight2D
var chunks := {}        # Vector2i -> {"floor":Node2D,"props":Node2D,"torches":[], "walls":[]}
var mon_views := {}     # monster dict id -> view
var loot_views := {}
var torches: Array = [] # [wx, wy, h, up, light]
var dark := .8
var light_tex: Texture2D
var cave_glow: Array = []
var pxo = null             # 도트 야외 (있으면 바닥·숲·소품을 이걸로)
var sh_layer: CanvasGroup
var low_layer: Node2D

func _ready() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1,1,1,1)); g.set_color(1, Color(1,1,1,0))
	g.add_point(.5, Color(1,1,1,.8))
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5,.5); gt.fill_to = Vector2(1,.5)
	gt.width = 256; gt.height = 256
	light_tex = gt

func iso(x: float, y: float) -> Vector2: return Vector2((x-y)*IW, (x+y)*IH)

static func hsh(x: int, y: int) -> int:
	return ((x * 73856093) & 0xFFFFFFFF) ^ ((y * 19349663) & 0xFFFFFFFF)

func _mk_light(p: Vector2, radius_tiles: float, energy: float, col: Color) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_tex
	l.texture_scale = radius_tiles * IW * 1.15 * 2.0 / 256.0
	l.energy = energy; l.color = col
	l.position = p; l.scale = Vector2(1, .66)
	l.blend_mode = Light2D.BLEND_MODE_ADD
	l.enabled = not G.safe_gfx
	return l

# ================= build =================
func build(area: Dictionary) -> void:
	for c in get_children(): c.queue_free()
	chunks.clear(); mon_views.clear(); loot_views.clear(); torches.clear(); cave_glow.clear()
	A = area; TSd = AS.tileset(A.th)
	dark = D.THEMES[A.th].dark
	if A.map.get("desert", false): dark = .48         # 사막은 밝게
	pxo = null
	if A.map.has("px"): dark = {"cave": .66, "crypt": .6}.get(A.th, .5)
	modulate_node = CanvasModulate.new()
	var k := 1.0 - dark
	modulate_node.color = Color(k*1.02, k, k*1.05) if not A.map.get("desert", false) else Color(minf(1, k*1.25), k*1.05, k*.78)
	if G.safe_gfx: modulate_node.color = Color.WHITE
	add_child(modulate_node)
	floor_layer = Node2D.new(); floor_layer.z_index = -20; add_child(floor_layer)
	if A.map.has("px"):
		pxo = (load("res://scripts/pxcave.gd") if A.th == "cave" else load("res://scripts/pxhall.gd") if A.th == "crypt" else preload("res://scripts/pxout.gd")).new(); pxo.setup(self, A.map)
		sh_layer = CanvasGroup.new(); sh_layer.z_index = -14; sh_layer.self_modulate = Color(1, 1, 1, .44); sh_layer.fit_margin = 0; sh_layer.clear_margin = 0; add_child(sh_layer)      # 그림자가 겹쳐도 더 진해지지 않게 한 덩어리로
		low_layer = Node2D.new(); low_layer.z_index = -13; add_child(low_layer)
	decal_node = preload("res://scripts/decals.gd").new(); decal_node.z_index = -15; add_child(decal_node)
	ysort = Node2D.new(); ysort.y_sort_enabled = true; add_child(ysort)
	parts_node = preload("res://scripts/parts.gd").new(); parts_node.z_index = 5; add_child(parts_node)
	fx_node = preload("res://scripts/fxview.gd").new(); fx_node.z_index = 10
	var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	fx_node.material = mat; add_child(fx_node)
	if A.map.has("px"): var wt := preload("res://scripts/pxweather.gd").new(); wt.world = self; wt.base = modulate_node.color; add_child(wt)
	var mp: Dictionary = A.map
	_stream(Vector2i(int(G.pl.x) / CH, int(G.pl.y) / CH), 0)
	# area-level fixed things
	for n in A.npcs: ysort.add_child(_npc_view(n))
	_objn = 0
	for o in A.objs:
		var v := preload("res://scripts/objview.gd").new(); v.o = o; v.position = iso(o.x, o.y) + Vector2(0, -14 if (o.k == "shrine" or o.k == "well") else 0)
		ysort.add_child(v); _objn += 1
		if not o.used and (o.k == "shrine" or o.k == "well"):
			var l := _mk_light(iso(o.x, o.y), 2.2, .7*dark, Color(.75,.6,1) if o.k == "shrine" else Color(.6,.85,1))
			add_child(l); v.light = l
	if A.floor == 0: add_child(_mk_light(iso(G.TOWN_FIRE.x, G.TOWN_FIRE.y), 9, .85*dark + .25, Color(1, .78, .55)))
	elif mp.has("fire"): add_child(_mk_light(iso(mp.fire.x, mp.fire.y), 14, .85*dark + (.0 if mp.has("px") else .3), Color(1, .92, .75)))
	for l in mp.get("links", []):
		add_child(_mk_light(iso(l.x, l.y), 3.2 if l.get("portal", false) else 2.4, .6*dark, Color(1, .35, .3) if l.get("portal", false) else Color(1,.85,.7)))
	for wid in mp.get("wps", {}):
		var wp: Vector2 = mp.wps[wid]; add_child(_mk_light(iso(wp.x, wp.y) + Vector2(0, -20), 2.2, .6*dark, Color(.7,.8,1)))
	hero_view = preload("res://scripts/heroview.gd").new(); hero_view.world = self; ysort.add_child(hero_view)
	var mv := preload("res://scripts/mercview.gd").new(); mv.world = self; ysort.add_child(mv)
	hero_light = _mk_light(Vector2.ZERO, D.THEMES[A.th].light, dark * 1.02, Color(1, .96, .9))
	add_child(hero_light)
	sync_dynamic()

## 주인공 주변 구역만 만들고, 멀어지면 지운다 (지도 전체를 한꺼번에 만들면 폰이 못 버팀)
const NEAR := 2         # 보이는 구역
## 구역 네모(화면 좌표)가 주인공 둘레 화면에서 얼마나 떨어졌나. 0 이하면 화면 안(큰 나무 여유 포함)
func _off(k: Vector2i) -> float:
	var h: Vector2 = iso(G.pl.x, G.pl.y); var c: Vector2 = iso((k.x + .5) * CH, (k.y + .5) * CH)
	var ax := absf(c.x - h.x); var dy := c.y - h.y; var hx := 620.0; var hy := 420.0 if dy > 0 else 290.0
	# 마름모 구역과 네모 화면: 가로·세로·빗변 세 방향으로 떨어진 거리 중 가장 큰 것
	return maxf(maxf(ax - hx - CH * 32.0, absf(dy) - hy - CH * 16.0), (ax * .5 + absf(dy)) - (hx * .5 + hy) - CH * 16.0)
func _stream_px(cc: Vector2i, extra: int) -> void:
	var nx: int = (int(A.map.W) + CH - 1) / CH; var ny: int = (int(A.map.H) + CH - 1) / CH
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var c := cc + Vector2i(dx, dy)
			if c.x < 0 or c.y < 0 or c.x >= nx or c.y >= ny or chunks.has(c): continue
			var o := _off(c)
			if o > 260: continue
			if o > 0:
				if extra <= 0: continue
				extra -= 1
			_build_chunk(c)
			chunks[c].props.visible = o <= 0; chunks[c].floor.visible = o <= 0
			for q in chunks[c].get("more", []): q.visible = o <= 0
	for k in chunks.keys():
		if _off(k) > 620:
			for tr in chunks[k].torches: torches.erase(tr)
			chunks[k].props.queue_free(); chunks[k].floor.queue_free()
			for q in chunks[k].get("more", []): q.queue_free()
			chunks.erase(k); return
func _stream(cc: Vector2i, extra := 1) -> void:
	if pxo != null: _stream_px(cc, extra); return
	var nx: int = (int(A.map.W) + CH - 1) / CH; var ny: int = (int(A.map.H) + CH - 1) / CH
	for r in range(0, NEAR + 2):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r: continue
				var c := cc + Vector2i(dx, dy)
				if c.x < 0 or c.y < 0 or c.x >= nx or c.y >= ny or chunks.has(c): continue
				if r > NEAR:                     # 곧 보일 구역은 한 프레임에 하나씩 미리
					if extra <= 0: return
					extra -= 1
				_build_chunk(c)
				var vis := r <= NEAR
				chunks[c].props.visible = vis; chunks[c].floor.visible = vis
				for q in chunks[c].get("more", []): q.visible = vis
	for k in chunks.keys():
		if maxi(absi(k.x - cc.x), absi(k.y - cc.y)) > NEAR + 2:
			for tr in chunks[k].torches: torches.erase(tr)
			chunks[k].props.queue_free(); chunks[k].floor.queue_free()
			for q in chunks[k].get("more", []): q.queue_free()
			chunks.erase(k)
			return                                # 지우기도 한 프레임에 하나씩

## 첫 화면을 단계별로 그리기 (튕기면 어느 단계였는지 기록에 남음)
const STAGES := ["빈 화면", "바닥", "소품·벽·인물", "효과", "조명"]
func set_stage(n: int) -> void:
	floor_layer.visible = n >= 1; decal_node.visible = n >= 1
	ysort.visible = n >= 2
	parts_node.visible = n >= 3; fx_node.visible = n >= 3
	for l in get_children():
		if l is PointLight2D: l.visible = n >= 4

func _build_chunk(c: Vector2i) -> void:
	if pxo != null: chunks[c] = pxo.chunk(c, floor_layer, sh_layer, low_layer, ysort); return
	var mp: Dictionary = A.map
	var fl := preload("res://scripts/floorchunk.gd").new()
	fl.A = A; fl.TSd = TSd; fl.c0 = c * CH; fl.size = Vector2i(CH, CH)
	floor_layer.add_child(fl)
	var props := Node2D.new(); props.y_sort_enabled = true
	ysort.add_child(props)
	var info := {"floor":fl, "props":props, "torches":[], "walls":[]}
	var field: bool = A.th == "field" or A.th == "town"
	var W: int = mp.W; var H: int = mp.H; var t: PackedByteArray = mp.t
	var is_wall := func(x: int, y: int) -> bool: return x < 0 or y < 0 or x >= W or y >= H or t[y*W+x] == 0
	for y in range(c.y*CH, mini(H, (c.y+1)*CH)):
		for x in range(c.x*CH, mini(W, (c.x+1)*CH)):
			var tv: int = t[y*W+x]
			var h := hsh(x, y)
			if tv != 0:
				var pid := -1; var sc := 1.0
				if field and tv == 2: pid = 138
				elif field and tv == 3: pid = 139
				elif not field and tv == 3: pid = 284; sc = .42
				if pid >= 0:
					var p := preload("res://scripts/prop.gd").new(); p.TSd = TSd if field else AS.A.tiles.dungeon; p.id = pid; p.sc = sc; p.position = iso(x+.5, y+.5)
					p.art = _entr_art(x, y) if field else "obj_stairs_up"; p.art_h = 150.0 if field else 130.0
					if p.art == "obj_gate_monastery": p.art_h = 260.0
					elif p.art == "obj_entr_tower": p.art_h = 240.0
					props.add_child(p)
				elif tv == 4:
					var p := preload("res://scripts/prop.gd").new(); p.cave = true; p.art = _entr_art(x, y); p.art_h = {"obj_entr_tower": 240.0, "obj_gate_monastery": 260.0}.get(p.art, 170.0); p.position = iso(x+.5, y+.5); props.add_child(p)
				elif tv == 1 and not field and _deco_art(x, y, h, is_wall, props): pass
				elif tv == 1 and not _zone(x, y) in [1, 40]:
					var did := _deco(x, y, h)
					if did >= 0:
						var p := preload("res://scripts/prop.gd").new(); p.TSd = AS.A.tiles.cave if A.map.get("desert", false) else TSd; p.id = did; p.position = iso(x+.5, y+.5) + Vector2(0, -.8); props.add_child(p)
				continue
			var adj := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if not is_wall.call(x+dx, y+dy): adj = true
			var dk = mp.get("deco", {}).get(Vector2i(x, y))
			if dk != null:
				var p := preload("res://scripts/prop.gd").new(); p.TSd = AS.A.tiles[dk[0]]; p.id = dk[1]; p.sc = dk[2]
				p.position = iso(x+.5, y+.5); p.tx = x; p.ty = y; props.add_child(p); info.walls.append(p)
				continue
			if field and A.map.get("desert", false) and _zone(x, y) == 40:     # 루트 골렌 성벽: 사암 벽
				if not adj: continue
				var fs: bool = not is_wall.call(x, y+1); var fe: bool = not is_wall.call(x+1, y)
				var sid := 73 if fs and fe else (65 if fs else (64 if fe else (77 if not is_wall.call(x+1, y+1) else 0)))
				if sid == 0:
					sid = 92 if (h % 3) else 94
				var pw := preload("res://scripts/prop.gd").new(); pw.TSd = AS.A.tiles.dungeon; pw.id = sid; pw.position = iso(x+.5, y+.5); pw.tx = x; pw.ty = y
				props.add_child(pw); info.walls.append(pw)
				continue
			# 2D 그림 자리: 동굴 벽은 바위 덩어리를 윤곽 따라 겹쳐 박기, 야외 가장자리도 같은 방식 (그림이 있을 때만)
			var rk := "cave_rock" if A.th == "cave" else ("out_edge" if field and not A.map.get("desert", false) else "")
			if rk != "" and adj and Art.has(rk):
				var n := Art.frames(rk)
				for q in 2 if (h % 3) == 0 else 1:
					var ap := preload("res://scripts/artprop.gd").new(); ap.id = rk; ap.fi = (h >> (q * 3)) % n
					ap.h = (90.0 if A.th == "cave" else 120.0) * (.75 + float((h >> 5) % 50) / 100.0); ap.flip = (h >> (q + 9)) % 2 == 0
					ap.position = iso(x + .5, y + .5) + Vector2(float((h >> 11) % 21) - 10.0, float((h >> 15) % 9) - 4.0) * (1 + q)
					ap.tx = x; ap.ty = y; props.add_child(ap); info.walls.append(ap)
				continue
			if field:
				var ob := _nature(x, y, h, adj)
				if ob.is_empty(): continue
				var p := preload("res://scripts/prop.gd").new(); p.TSd = TSd; p.id = ob[0]; p.sc = ob[1]
				p.position = iso(x+.5, y+.5) + ob[2]; p.tx = x; p.ty = y; props.add_child(p); info.walls.append(p)
				continue
			if not adj: continue
			var wset := _wall_set()
			if wset != "" and Art.has(wset):
				var wb := preload("res://scripts/wallblock.gd").new(); wb.id = wset; wb.tx = x; wb.ty = y
				wb.face_s = not is_wall.call(x, y + 1); wb.face_e = not is_wall.call(x + 1, y)
				wb.position = iso(x + .5, y + .5); props.add_child(wb); info.walls.append(wb)
				continue
			var wid := _wall_id(not is_wall.call(x, y+1), not is_wall.call(x+1, y), not is_wall.call(x+1, y+1), h)
			if wid == 0: continue
			var p := preload("res://scripts/prop.gd").new(); p.TSd = TSd; p.id = wid; p.position = iso(x+.5, y+.5); p.tx = x; p.ty = y
			props.add_child(p); info.walls.append(p)
			if wid == 102 or wid == 103:
				var tw := Vector2(x+1.15, y+.5) if wid == 102 else Vector2(x+.5, y+1.15)
				var l := _mk_light(iso(tw.x, tw.y) + Vector2(0, -62), 2.6, .85*dark + .15, Color(1, .62, .3))
				props.add_child(l)
				var tr := [tw.x, tw.y, h, 62, l]
				info.torches.append(tr); torches.append(tr)
	chunks[c] = info

## 야외 입구 그림: 어디로 이어지는지 보고 고름 (탑·수도원 정문·묘지)
func _entr_art(x: int, y: int) -> String:
	for l in A.map.get("links", []):
		if int(l.x) == x and int(l.y) == y:
			match int(l.to):
				21: return "obj_entr_tower"
				27, 28: return "obj_gate_monastery"
				8, 9, 10, 11, 12, 62: return "obj_entr_cave"
	return "obj_entr_crypt"

## 던전 묶음(타일셋): 묘지·탑 = crypt, 막사·감옥 = jail, 안뜰·성당·지하 묘지 = cathedral
func _tset() -> String: return Art.tset_of(A)
func _wall_set() -> String: return "" if A.th == "cave" else "wall_" + _tset()
## 던전 바닥 장식(그림 자리 deco_<묶음>_1~5): 벽 가까운 바닥에 드문드문
func _deco_art(x: int, y: int, h: int, is_wall: Callable, props: Node2D) -> bool:
	var set_ := _tset()
	if not Art.has("deco_%s_1" % set_) or h % 19 != 0: return false
	var near := false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if is_wall.call(x + d.x, y + d.y): near = true
	if not near: return false
	var ids := []
	for k in range(1, 6):
		if Art.has("deco_%s_%d" % [set_, k]): ids.append("deco_%s_%d" % [set_, k])
	var ap := preload("res://scripts/artprop.gd").new(); ap.id = ids[(h >> 4) % ids.size()]; ap.h = 70.0 + float((h >> 8) % 40)
	ap.flip = (h >> 3) % 2 == 0; ap.position = iso(x + .5, y + .5); ap.tx = x; ap.ty = y; props.add_child(ap)
	return true

## outdoor blockers: mixed forest (4 tree families picked by region so groves feel coherent), boulders, rock spires,
## a few cliff stacks — at least 3–4 variants of everything, randomly scaled and nudged so nothing looks tiled.
const TREES := [[240,241,242,243],[244,245,246,247],[248,249,250,251],[252,253,254,255]]
func _nature(x: int, y: int, h: int, adj: bool) -> Array:
	if A.map.get("desert", false):     # 사막: 바위·절벽 위주, 가끔 마른 나무
		var jit := Vector2(((h >> 3) % 21) - 10, ((h >> 8) % 11) - 5)
		var r2 := (h >> 4) % 100
		if not adj and r2 > 55: return []
		if r2 < 12: return [TREES[1][(h >> 6) % 4], .9, jit]
		if r2 < 50: return [[138, 139, 140, 141][(h >> 6) % 4], .85 + ((h >> 11) % 7) * .06, jit * .5]
		if r2 < 75: return [[132, 133, 134, 135][(h >> 6) % 4], 1.0, Vector2.ZERO]
		return [[48, 52, 56, 60, 64, 68][(h >> 6) % 6], 1.0, Vector2.ZERO]
	var town: bool = _zone(x, y) == 1
	var region: int = int((x / 11) * 7 + (y / 9) * 13 + (x / 23) * 5) % 4
	if town and region == 1: region = 3          # no dead trees in the camp
	var jitter := Vector2(((h >> 3) % 21) - 10, ((h >> 8) % 11) - 5)
	var sc := .85 + ((h >> 11) % 7) * .05
	if not adj:
		if (h >> 4) % 100 < (62 if not town else 70):
			var fam: Array = TREES[region if (h >> 13) % 5 else (h >> 15) % 4]
			return [fam[(h >> 6) % 4], sc, jitter]
		if (h >> 4) % 100 < 70: return [[138, 139, 140, 141][(h >> 6) % 4], sc, jitter * .5]
		return []
	var r := (h >> 2) % 100
	if r < 52:
		var fam: Array = TREES[region if r % 3 else (h >> 15) % 4]
		return [fam[(h >> 6) % 4], sc, jitter * .6]
	if r < 74: return [[138, 139, 140, 141][(h >> 6) % 4], sc, Vector2.ZERO]
	if r < 86: return [[132, 133, 134, 135][(h >> 6) % 4], sc, Vector2.ZERO]
	if town: return [[104, 105, 107, 110][(h >> 6) % 4], 1.0, Vector2.ZERO]
	return [[48, 52, 56, 60, 64, 68][(h >> 6) % 6], 1.0, Vector2.ZERO]

func _zone(x: int, y: int) -> int:
	var mp: Dictionary = A.map
	if mp.has("zone"): return mp.zone[y * mp.W + x]
	return 0

func _wall_id(fs: bool, fe: bool, fse: bool, h: int) -> int:
	if A.th == "field" or A.th == "town":
		if fs and fe: return 56 if h % 2 else 60
		if fs: return 48 if h % 2 else 52
		if fe: return 49 if h % 2 else 53
		if fse: return 56 if h % 2 else 60
		return 0
	# 원칙처럼 앞쪽(화면 아래쪽) 벽은 그리지 않는다 — 바닥이 북·서쪽에만 있는 벽 = 앞벽
	if A.th == "cave":
		if fs and fe: return 73
		if fs: return [65, 69, 65, 69, 97, 99][(h >> 3) % 6]
		if fe: return [64, 68, 64, 68, 96, 98][(h >> 3) % 6]
		if fse: return 77
		return 0
	if fs and fe: return 73
	if fs:
		if h % 11 == 0: return [97,99,101,105,107,109][(h >> 4) % 6]
		if h % 9 == 0: return 103
		return 65 if h % 2 else 69
	if fe:
		if h % 11 == 0: return [96,98,100,104,106,108][(h >> 4) % 6]
		if h % 9 == 0: return 102
		return 64 if h % 2 else 68
	if fse: return 77
	return 0

const DECO := {"dungeon":{"common":[176,177,178,179,180,181,196,197,198,199,200,201],"edge":[146,147,162,163,144,145,160,161,182,183,151,148,149,166,167,136,137],"rare":[128,129,130,131,194,195,196,197,120,124,134,135]},
	"cave":{"common":[46,47,48,49,50,51,52,53,54,55],"edge":[132,133,134,135,144,145,146,147,150,151,152,153,128,129,130,131],"rare":[148,149,160,161,162,163]},
	"grass":{"common":[112,113,114,115,120,121,122,123,124,125,126,127],"edge":[128,129,130,131,136,137,116,117,118,119],"rare":[132,133,134,135]}}
func _deco(x: int, y: int, h: int) -> int:
	var set_: Dictionary = DECO.grass if A.th == "field" else (DECO.cave if A.th == "cave" else DECO.dungeon)
	if A.map.get("desert", false): set_ = DECO.cave
	var mp: Dictionary = A.map; var W: int = mp.W
	if _zone(x, y) == 17 and h % 9 == 0: return [140,141,142,143][(h >> 3) % 4]
	var near: bool = mp.t[(y-1)*W+x] == 0 or mp.t[y*W+x-1] == 0
	if near and h % 13 == 0: return set_.edge[(h >> 5) % set_.edge.size()]
	if h % 23 == 0: return set_.common[(h >> 4) % set_.common.size()]
	if near and h % 97 == 5: return set_.rare[(h >> 6) % set_.rare.size()]
	return -1

func _npc_view(n: Dictionary) -> Node2D:
	var v := preload("res://scripts/npcview.gd").new(); v.n = n; v.position = iso(n.x, n.y)
	if n.k == "fire":
		var l := _mk_light(Vector2.ZERO, 4, .5, Color(1, .6, .3)); v.add_child(l); v.light = l
	return v

# ================= per frame =================
var _vis_rect := Rect2()
var _objn := 0
func _process(_dt: float) -> void:
	if A.is_empty() or G.area != A: return
	while _objn < A.objs.size():     # 나중에 생긴 오브젝트 (내 시체 등)
		var o: Dictionary = A.objs[_objn]; _objn += 1
		var v := preload("res://scripts/objview.gd").new(); v.o = o; v.position = iso(o.x, o.y); ysort.add_child(v)
	sync_dynamic()
	var pp := iso(G.pl.x, G.pl.y)
	hero_light.position = pp + Vector2(0, -18)
	# stream chunks: only chunks near the camera are visible (keeps y-sort and lights cheap on huge maps)
	var cam: Vector2 = G.cam
	var cc := Vector2i(int(cam.x) / CH, int(cam.y) / CH)
	_stream(cc)
	for key in chunks:
		var vis: bool = _off(key) <= 0 if pxo != null else absi(key.x - cc.x) <= NEAR and absi(key.y - cc.y) <= NEAR
		var ch: Dictionary = chunks[key]
		if ch.props.visible != vis: ch.props.visible = vis
		if ch.floor.visible != vis:
			ch.floor.visible = vis
			for q in ch.get("more", []): q.visible = vis
	# torch flicker
	for tr in torches:
		var l: PointLight2D = tr[4]
		if l.is_visible_in_tree(): l.energy = (.85*dark + .15) * (1.0 + .08*sin(G.time*9 + tr[2]))
	# fade walls in front of the hero
	if pxo != null: _fade_px(pp); return
	var pd: float = G.pl.x + G.pl.y; var pdx: float = G.pl.x - G.pl.y
	var pc := Vector2i(int(G.pl.x) / CH, int(G.pl.y) / CH)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var ch = chunks.get(pc + Vector2i(dx, dy))
			if ch == null: continue
			for w in ch.walls:
				var dd: float = w.tx + w.ty + 1
				var fade := dd > pd and dd - pd < 7 and absf((w.tx - w.ty) - pdx) < 3.6
				var a := .3 if fade else 1.0
				if w.modulate.a != a: w.modulate.a = a

## 도트 야외: 주인공 몸을 실제로 가리는 앞쪽 나무·건물만 부드럽게 흐려짐
func _fade_px(pp: Vector2) -> void:
	var body := pp + Vector2(0, -34); var pc := Vector2i(int(G.pl.x) / CH, int(G.pl.y) / CH)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var ch = chunks.get(pc + Vector2i(dx, dy))
			if ch == null: continue
			for w in ch.walls:
				var a := 1.0
				if w.position.y > pp.y:
					var sz: Vector2 = w.r0.size * w.scale; var o: Vector2 = w.position + w.offset * w.scale
					if Rect2(o, sz).grow_individual(-sz.x * .12, 0, -sz.x * .12, 0).has_point(body): a = .34
				if absf(w.modulate.a - a) > .01: w.modulate.a = move_toward(w.modulate.a, a, .08)

func sync_dynamic() -> void:
	# monsters
	var alive := {}
	for m in A.mons:
		if not m.has("vid"): m.vid = randi()
		var id: int = m.vid
		alive[id] = true
		if not mon_views.has(id):
			var v := preload("res://scripts/monview.gd").new(); v.m = m; v.world = self
			ysort.add_child(v); mon_views[id] = v
	for id in mon_views.keys():
		if not alive.has(id): mon_views[id].queue_free(); mon_views.erase(id)
	# loot
	var la := {}
	for l in A.loot:
		if not l.has("vid"): l.vid = randi()
		la[l.vid] = true
		if not loot_views.has(l.vid):
			var v := preload("res://scripts/lootview.gd").new(); v.l = l; v.position = iso(l.x, l.y)
			ysort.add_child(v); loot_views[l.vid] = v
	for id in loot_views.keys():
		if not la.has(id): loot_views[id].queue_free(); loot_views.erase(id)

## nearest light for projected shadows: returns [dir(Vector2 screen), len, warm]
func light_at(wx: float, wy: float, is_self: bool) -> Array:
	var best = null; var bd := 6.0
	var cc := Vector2i(int(wx) / CH, int(wy) / CH)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var ch = chunks.get(cc + Vector2i(dx, dy))
			if ch == null: continue
			for t in ch.torches:
				var d := Vector2(t[0]-wx, t[1]-wy).length()
				if d < bd: bd = d; best = t
	var lp: Vector2; var warm := 0.0
	if A.floor == 0:
		var d := Vector2(G.TOWN_FIRE.x-wx, G.TOWN_FIRE.y-wy).length()
		if d < 9 and d < bd: bd = d; best = [G.TOWN_FIRE.x, G.TOWN_FIRE.y]
	if best != null: lp = Vector2(best[0], best[1]); warm = clampf(1.2 - bd/4.5, 0, 1)
	elif not is_self: lp = Vector2(G.pl.x, G.pl.y); bd = lp.distance_to(Vector2(wx, wy))
	else: return [Vector2(-.5, -.86), .55, 0.0]
	var dv := iso(wx, wy) - iso(lp.x, lp.y)
	if dv.length() < 2: return [Vector2(-.5, -.86), .3, warm]
	return [dv.normalized(), clampf(.35 + bd*.12, .4, 1.1), warm]
