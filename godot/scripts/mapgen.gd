class_name MapGen
## D2-style irregular areas.
##  field  : open wilderness with organic borders (value-noise mass + smoothing), forest groves and rock outcrops,
##           winding dirt roads, preset landmarks (ruins, graveyards, abandoned camps).
##  crypt  : varied room shapes (rect / octagon / round / cross / L / long gallery), bent corridors, side niches,
##           statue & column rows inside big halls.
##  cave   : cellular-automaton tunnels (Den of Evil style) with chambers.
##  town   : hand-shaped organic camp (fixed seed) — palisade, tents, campfire square.
## Tile codes: 0 blocked, 1 floor, 2 exit/stairs, 3 entrance, 4 side-cave mouth.
## Extra layers: road (PackedByteArray 1 = dirt/cobble path), deco {Vector2i: [tileset, id, scale]} for blocked cells
## that must show a specific object (ruin wall, statue, tent …) instead of the generic forest/wall.

static func bfs(t: PackedByteArray, W: int, H: int, sx: int, sy: int) -> PackedInt32Array:
	var d := PackedInt32Array(); d.resize(W*H); d.fill(-1)
	var q := PackedInt32Array([sy*W+sx]); d[sy*W+sx] = 0
	var h := 0
	while h < q.size():
		var i := q[h]; h += 1
		var x := i % W; var y := i / W
		for o in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var nx: int = x + o.x; var ny: int = y + o.y
			if nx < 0 or ny < 0 or nx >= W or ny >= H: continue
			var j := ny*W + nx
			if t[j] != 0 and d[j] < 0:
				d[j] = d[i] + 1; q.append(j)
	return d

static func gen(th: String, big: bool) -> Dictionary:
	if th == "field": return gen_field(big)
	if th == "cave": return gen_cave(big)
	return gen_dungeon(big)

# ---------------------------------------------------------------- helpers
class Grid:
	var W: int
	var H: int
	var t: PackedByteArray
	var road: PackedByteArray
	var deco := {}
	func _init(w: int, h: int) -> void:
		W = w; H = h; t = PackedByteArray(); t.resize(W*H); road = PackedByteArray(); road.resize(W*H)
	func inb(x: int, y: int) -> bool: return x > 0 and y > 0 and x < W-1 and y < H-1
	func g(x: int, y: int) -> int: return t[y*W+x] if x >= 0 and y >= 0 and x < W and y < H else 0
	func s(x: int, y: int, v: int) -> void:
		if inb(x, y): t[y*W+x] = v
	func disc(cx: float, cy: float, r: float, v := 1) -> void:
		for y in range(int(cy - r) - 1, int(cy + r) + 2):
			for x in range(int(cx - r) - 1, int(cx + r) + 2):
				if (x + .5 - cx) * (x + .5 - cx) + (y + .5 - cy) * (y + .5 - cy) <= r * r: s(x, y, v)
	func rect(x0: int, y0: int, w: int, h: int, v := 1) -> void:
		for y in range(y0, y0 + h):
			for x in range(x0, x0 + w): s(x, y, v)
	## smooth: floor if >= 5 of 9 neighbours are floor (removes single-tile specks, rounds corners)
	func smooth(passes := 1, keep_road := true) -> void:
		for _p in passes:
			var n := t.duplicate()
			for y in range(1, H-1):
				for x in range(1, W-1):
					if keep_road and road[y*W+x]: continue
					var c := 0
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							if t[(y+dy)*W + x+dx] != 0: c += 1
					n[y*W+x] = 1 if c >= 5 else 0
			t = n
	## blocked blobs smaller than `mn` cells become floor (no lonely pillars in the middle of a field)
	func fill_small_islands(mn: int) -> void:
		var seen := PackedByteArray(); seen.resize(W*H)
		for i in W*H:
			if t[i] != 0 or seen[i]: continue
			var comp := PackedInt32Array([i]); seen[i] = 1; var h := 0; var touches_edge := false
			while h < comp.size():
				var j := comp[h]; h += 1
				var x := j % W; var y := j / W
				if x == 0 or y == 0 or x == W-1 or y == H-1: touches_edge = true
				for o in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
					var nx: int = x + o.x; var ny: int = y + o.y
					if nx < 0 or ny < 0 or nx >= W or ny >= H: continue
					var k := ny*W + nx
					if t[k] == 0 and not seen[k]: seen[k] = 1; comp.append(k)
				if comp.size() > mn: break
			if comp.size() <= mn and not touches_edge:
				for j in comp:
					if not deco.has(Vector2i(j % W, j / W)): t[j] = 1
	func worm(x: float, y: float, dir: float, steps: int, r: float, wiggle := .35, mark_road := false) -> Vector2:
		for _i in steps:
			disc(x, y, r)
			if mark_road:
				for yy in range(int(y) - 1, int(y) + 1):
					for xx in range(int(x) - 1, int(x) + 1):
						if inb(xx, yy): road[yy*W+xx] = 1
			dir += randf_range(-wiggle, wiggle)
			x = clampf(x + cos(dir), 3, W - 4); y = clampf(y + sin(dir), 3, H - 4)
		return Vector2(x, y)

static func vnoise(W: int, H: int, cell: int, seed_: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	var gw := W / cell + 2; var gh := H / cell + 2
	var g := PackedFloat32Array(); g.resize(gw*gh)
	for i in g.size(): g[i] = rng.randf()
	var out := PackedFloat32Array(); out.resize(W*H)
	for y in H:
		for x in W:
			var fx := float(x) / cell; var fy := float(y) / cell
			var ix := int(fx); var iy := int(fy); var tx := smoothstep(0.0, 1.0, fx - ix); var ty := smoothstep(0.0, 1.0, fy - iy)
			var a := lerpf(g[iy*gw+ix], g[iy*gw+ix+1], tx); var b := lerpf(g[(iy+1)*gw+ix], g[(iy+1)*gw+ix+1], tx)
			out[y*W+x] = lerpf(a, b, ty)
	return out

static func _finish(G_: Grid, rooms: Array, s: Dictionary) -> Dictionary:
	var W := G_.W; var H := G_.H; var t := G_.t
	var d := bfs(t, W, H, s.cx, s.cy)
	for i in t.size():
		if t[i] != 0 and d[i] < 0: t[i] = 0
	rooms = rooms.filter(func(r): return d[r.cy*W + r.cx] >= 0)
	if not rooms.has(s): rooms.push_front(s)
	var far: Dictionary = s; var fd := -1
	for r in rooms:
		var v: int = d[r.cy*W + r.cx]
		if v > fd: fd = v; far = r
	rooms.sort_custom(func(a, b): return d[a.cy*W+a.cx] < d[b.cy*W+b.cx])
	# 입구·출구는 방 가운데가 아니라 뒤쪽 벽(북·서)에 붙인다 — 벽에 박힌 계단처럼
	var wallspot := func(r: Dictionary) -> Vector2i:
		var best := Vector2i(r.cx, r.cy); var bd := 999
		for dir in [Vector2i(0, -1), Vector2i(-1, 0)]:
			var p := Vector2i(r.cx, r.cy); var k := 0
			while k < 12 and t[(p.y + dir.y)*W + p.x + dir.x] != 0: p += dir; k += 1
			if t[(p.y + dir.y)*W + p.x + dir.x] == 0 and k < bd and t[p.y*W + p.x] == 1: bd = k; best = p
		return best
	var sp: Vector2i = wallspot.call(s); var fp: Vector2i = wallspot.call(far)
	if fp == sp: fp = Vector2i(far.cx, far.cy)
	t[fp.y*W + fp.x] = 2; t[sp.y*W + sp.x] = 3
	var free := func(x: int, y: int) -> bool: return x > 0 and y > 0 and x < W-1 and y < H-1 and t[y*W+x] == 1
	var near := func(x: int, y: int) -> Vector2:
		for r in range(1, 6):
			for dy in range(-r, r+1):
				for dx in range(-r, r+1):
					if free.call(x+dx, y+dy) and free.call(x+dx+1, y+dy) and free.call(x+dx, y+dy+1):
						return Vector2(x+dx+.5, y+dy+.5)
		return Vector2(x+.5, y+.5)
	var st: Vector2 = Vector2(sp.x+1.5, sp.y+1.5) if free.call(sp.x+1, sp.y+1) else near.call(sp.x+1, sp.y+1)
	var wp: Vector2 = Vector2(s.cx+2.5, s.cy+.5) if free.call(s.cx+2, s.cy) else near.call(s.cx+2, s.cy-1)
	# deco cells must stay blocked; drop any that ended up unreachable-floor-adjacent junk
	return {"W":W,"H":H,"t":t,"road":G_.road,"deco":G_.deco,"rooms":rooms,"start":st,"entr":Vector2(sp.x+.5, sp.y+.5),
		"stairs":Vector2(fp.x+.5, fp.y+.5),"far":far,"wpPos":wp,"dist":d}

# ---------------------------------------------------------------- field (wilderness)
static func gen_field(big: bool) -> Dictionary:
	var W := 150 if big else 96; var H := 112 if big else 76
	var g := Grid.new(W, H)
	var n1 := vnoise(W, H, 11, randi()); var n2 := vnoise(W, H, 4, randi()); var n3 := vnoise(W, H, 26, randi())
	for y in range(2, H-2):
		for x in range(2, W-2):
			# warped radial falloff → a ragged, non-rectangular outline with bays and peninsulas;
			# mid/low-frequency noise → groves and rock fields of every size inside
			var u := (x - W/2.0) / (W/2.0); var v0 := (y - H/2.0) / (H/2.0)
			var rad := sqrt(u*u*.55 + v0*v0*.75) + (n3[y*W+x] - .5) * .9
			var v := n1[y*W+x]*.66 + n2[y*W+x]*.34 - maxf(0.0, rad - .55) * 1.6
			g.t[y*W+x] = 1 if v > .40 else 0
	# winding roads: two long west→east tracks and a north→south one so the zone reads as one region
	var ends := []
	for k in (3 if big else 2):
		var e := g.worm(4, randf_range(H*.2, H*.8), randf_range(-.3, .3), int(W*1.25), 1.6, .28, true)
		ends.append(e)
	g.worm(randf_range(W*.3, W*.7), 4, PI/2 + randf_range(-.3, .3), int(H*1.2), 1.5, .3, true)
	g.smooth(2)
	g.fill_small_islands(5)
	# clearings (spawn rooms / points of interest)
	var rooms: Array = []
	var k := 0
	while k < 5000 and rooms.size() < (58 if big else 32):
		k += 1
		var cx := randi_range(7, W-8); var cy := randi_range(7, H-8)
		if g.g(cx, cy) == 0: continue
		var ok := true
		for r in rooms:
			if absi(r.cx-cx) < 11 and absi(r.cy-cy) < 11: ok = false; break
		if not ok: continue
		g.disc(cx + .5, cy + .5, randf_range(3, 5))
		rooms.append({"x":cx-4,"y":cy-4,"w":9,"h":9,"cx":cx,"cy":cy})
	# landmarks inside a few clearings
	for i in rooms.size():
		var r: Dictionary = rooms[i]
		match i % 9:
			2: _ruin(g, r.cx, r.cy)
			5: _graveyard(g, r.cx, r.cy)
			7: _camp(g, r.cx, r.cy)
	var s: Dictionary = rooms[0]
	for r in rooms:
		if r.cx < s.cx: s = r
	return _finish(g, rooms, s)

## broken stone walls in a ring (D2 ruins)
static func _ruin(g: Grid, cx: int, cy: int) -> void:
	var R := 3
	for y in range(cy - R, cy + R + 1):
		for x in range(cx - R, cx + R + 1):
			var edge := absi(x - cx) == R or absi(y - cy) == R
			if edge and randf() < .62 and not (absi(x - cx) <= 0 or absi(y - cy) <= 0):
				g.s(x, y, 0); g.deco[Vector2i(x, y)] = ["grass", [216, 217, 218, 220, 221, 222][randi() % 6], 1.0]
## tombstones in rows
static func _graveyard(g: Grid, cx: int, cy: int) -> void:
	for y in range(cy - 2, cy + 3, 2):
		for x in range(cx - 3, cx + 4, 2):
			if randf() < .75 and (x != cx or y != cy):
				g.s(x, y, 0); g.deco[Vector2i(x, y)] = ["grass", [140, 141, 142, 143][randi() % 4], .8]
## abandoned camp: tents and crates around a cold fire
static func _camp(g: Grid, cx: int, cy: int) -> void:
	var pts := [[cx - 3, cy - 2, 72], [cx + 2, cy - 3, 75], [cx - 2, cy + 3, 98], [cx + 3, cy + 2, 100]]
	for p in pts:
		g.s(p[0], p[1], 0); g.deco[Vector2i(p[0], p[1])] = ["grass", p[2], 1.0]

# ---------------------------------------------------------------- crypt (rooms & halls)
static func _room(g: Grid, shape: int, x: int, y: int, w: int, h: int) -> void:
	match shape:
		0: g.rect(x, y, w, h)
		1: # octagon
			var c := mini(w, h) / 3
			for yy in range(y, y + h):
				for xx in range(x, x + w):
					var dx := mini(xx - x, x + w - 1 - xx); var dy := mini(yy - y, y + h - 1 - yy)
					if dx + dy >= c: g.s(xx, yy, 1)
		2: # round
			var rx := w / 2.0; var ry := h / 2.0
			for yy in range(y, y + h):
				for xx in range(x, x + w):
					var u := (xx + .5 - x - rx) / rx; var v := (yy + .5 - y - ry) / ry
					if u*u + v*v <= 1.0: g.s(xx, yy, 1)
		3: # cross
			g.rect(x + w/3, y, w - 2*(w/3), h); g.rect(x, y + h/3, w, h - 2*(h/3))
		4: # L
			g.rect(x, y, w, h/2 + 1); g.rect(x, y, w/2 + 1, h)
		5: # long gallery
			g.rect(x, y + h/3, w, maxi(3, h/3))
		6: # ㄷ자
			g.rect(x, y, w, h/3 + 1); g.rect(x, y, w/3 + 1, h); g.rect(x, y + h - h/3 - 1, w, h/3 + 1)
		7: # T자
			g.rect(x, y, w, h/3 + 1); g.rect(x + w/3, y, w - 2*(w/3), h)
		8: # 모서리가 계단처럼 깎인 방
			g.rect(x + 2, y, w - 4, h); g.rect(x, y + 2, w, h - 4); g.rect(x + 1, y + 1, w - 2, h - 2)

## 지은 던전의 불규칙함(원칙식): 벽감·튀어나온 기둥·방 안 기둥 줄·반쯤 막힌 칸막이·무너진 돌무더기
static func _breakup(g: Grid, rooms: Array) -> void:
	var D4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for r in rooms:
		# 가장자리: 바깥으로 파인 벽감 / 안으로 튀어나온 벽 기둥
		for yy in range(r.y - 1, r.y + r.h + 1):
			for xx in range(r.x - 1, r.x + r.w + 1):
				if g.g(xx, yy) == 0: continue
				for d in D4:
					var o: Vector2i = Vector2i(xx, yy) + d
					if g.g(o.x, o.y) != 0: continue
					var o2: Vector2i = o + d
					var side := Vector2i(d.y, d.x)
					if randf() < .07 and g.g(o2.x, o2.y) == 0 and g.g(o.x + side.x, o.y + side.y) == 0 and g.g(o.x - side.x, o.y - side.y) == 0:
						g.s(o.x, o.y, 1)                                          # 벽감 1칸
						if randf() < .5 and g.g(o2.x + d.x, o2.y + d.y) == 0: g.s(o2.x, o2.y, 1)
					elif randf() < .05:
						var inn: Vector2i = Vector2i(xx, yy) - d
						if g.g(inn.x, inn.y) != 0 and g.g(xx + side.x, yy + side.y) != 0 and g.g(xx - side.x, yy - side.y) != 0:
							g.s(xx, yy, 0)                                    # 튀어나온 벽 기둥
		var big: bool = r.w >= 10 and r.h >= 9
		if big and r.shape in [0, 8] and randf() < .45:                   # 방 안 기둥 줄
			for py in range(r.y + 2, r.y + r.h - 2, 3):
				for px in range(r.x + 2, r.x + r.w - 2, 3):
					if px != r.cx and py != r.cy: g.s(px, py, 0)
		elif big and r.shape == 0 and randf() < .35:                      # 반쯤 막힌 칸막이(가운데 틈)
			var gap := randi_range(2, 3)
			if r.w > r.h:
				var lx: int = r.x + r.w / 2
				for py in range(r.y + 1, r.y + r.h - 1):
					if absi(py - r.cy) > gap / 2: g.s(lx, py, 0)
			else:
				var ly: int = r.y + r.h / 2
				for px in range(r.x + 1, r.x + r.w - 1):
					if absi(px - r.cx) > gap / 2: g.s(px, ly, 0)
		for _i in randi_range(0, 2):                                         # 무너진 돌무더기
			var px := randi_range(r.x + 1, r.x + r.w - 2); var py := randi_range(r.y + 1, r.y + r.h - 2)
			if absi(px - r.cx) + absi(py - r.cy) > 2: g.s(px, py, 0)

static func gen_dungeon(big: bool) -> Dictionary:
	var W := 104 if big else 72; var H := W
	var g := Grid.new(W, H)
	var rooms: Array = []; var N := 30 if big else 16
	var k := 0
	while rooms.size() < N and k < 4000:
		k += 1
		var shape := randi() % 9
		var w := randi_range(7, 16 if big else 12); var h := randi_range(7, 14 if big else 11)
		if shape == 5: w = randi_range(12, 20); h = randi_range(6, 9)
		if randf() < .5 and shape == 5: var tmp := w; w = h; h = tmp
		var x := randi_range(2, W - w - 3); var y := randi_range(2, H - h - 3)
		var ok := true
		for r in rooms:
			if x < r.x + r.w + 3 and x + w + 3 > r.x and y < r.y + r.h + 3 and y + h + 3 > r.y: ok = false; break
		if not ok: continue
		_room(g, shape, x, y, w, h)
		var room := {"x":x,"y":y,"w":w,"h":h,"cx":x + w/2,"cy":y + h/2,"shape":shape}
		g.s(room.cx, room.cy, 1)
		rooms.append(room)
		# statue / column rows in big plain halls
		if (shape == 0 or shape == 1) and w >= 10 and h >= 9 and randf() < .6:
			var ids := [128, 129, 130, 131] if randf() < .5 else [110, 111]
			for px in range(x + 3, x + w - 3, 3):
				for py in [y + 2, y + h - 3]:
					g.s(px, py, 0); g.deco[Vector2i(px, py)] = ["dungeon", ids[randi() % ids.size()], 1.0]
	# corridors: Prim tree over room centres, each corridor bends through a random midpoint
	var corr := func(a: Dictionary, b: Dictionary) -> void:
		var cw := 3 if randf() < .3 else 2
		var mid := Vector2i(randi_range(mini(a.cx, b.cx), maxi(a.cx, b.cx)), randi_range(mini(a.cy, b.cy), maxi(a.cy, b.cy)))
		var pts := [Vector2i(a.cx, a.cy), Vector2i(mid.x, a.cy), mid, Vector2i(mid.x, b.cy), Vector2i(b.cx, b.cy)]
		for i in pts.size() - 1:
			var p: Vector2i = pts[i]; var q: Vector2i = pts[i + 1]
			while p != q:
				for j in cw:
					if p.x == q.x: g.s(p.x + j, p.y, 1)
					else: g.s(p.x, p.y + j, 1)
				p += Vector2i(signi(q.x - p.x), signi(q.y - p.y)) if p.x == q.x or p.y == q.y else Vector2i(signi(q.x - p.x), 0)
	var inT: Array = [rooms[0]]; var out: Array = rooms.slice(1)
	while not out.is_empty():
		var bi := 0; var bj := 0; var bd := 1 << 30
		for i in inT.size():
			for j in out.size():
				var dd: int = absi(inT[i].cx - out[j].cx) + absi(inT[i].cy - out[j].cy)
				if dd < bd: bd = dd; bi = i; bj = j
		corr.call(inT[bi], out[bj]); inT.append(out.pop_at(bj))
	for _i in (7 if big else 3):
		var a: Dictionary = rooms.pick_random(); var b: Dictionary = rooms.pick_random()
		if a != b and absi(a.cx - b.cx) + absi(a.cy - b.cy) < 44: corr.call(a, b)
	# dead-end niches off corridors (D2 crypts are full of these)
	for _i in (14 if big else 7):
		var r: Dictionary = rooms.pick_random()
		var dir: Vector2i = [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)].pick_random()
		var p := Vector2i(r.cx, r.cy)
		var steps := 0
		while g.g(p.x, p.y) != 0 and steps < 30: p += dir; steps += 1
		for j in randi_range(3, 7):
			g.s(p.x, p.y, 1); g.s(p.x + dir.y, p.y + dir.x, 1); p += dir
	_breakup(g, rooms)
	var s: Dictionary = rooms[0]
	for r in rooms:
		if r.cx + r.cy < s.cx + s.cy: s = r
	return _finish(g, rooms, s)

## 도트로 꾸민 벽돌 던전(납골당·탑·구휼원)
static func gen_hall(big: bool, f: int, down: bool) -> Dictionary:
	var res := {}; var bn := -1                             # 시작 방이 떨어져 나온 좁은 판은 버리고 다시
	for t in 8:
		var q := gen_dungeon(big); var n := 0
		for z in q.t: if z != 0: n += 1
		if n > bn: bn = n; res = q
		if n > (2500 if big else 1000): break
	var g := Grid.new(res.W, res.H); res.zone_id = f; PM.hall(g, res, f, down); return res

# ---------------------------------------------------------------- cave
static func gen_cave(big: bool) -> Dictionary:
	var W := 96 if big else 70; var H := 80 if big else 60
	var g := Grid.new(W, H)
	for y in range(2, H-2):
		for x in range(2, W-2):
			g.t[y*W+x] = 1 if randf() < .47 else 0
	g.smooth(4, false)
	# tunnels through the whole cave so chambers connect, then chambers
	var p := Vector2(5, H/2.0)
	for _i in 4:
		p = g.worm(p.x, p.y, randf_range(-.5, .5) + (0.0 if p.x < W/2.0 else PI), int(W*.6), 1.4, .45)
	var rooms: Array = []
	var k := 0
	while k < 3000 and rooms.size() < (22 if big else 12):
		k += 1
		var cx := randi_range(6, W-7); var cy := randi_range(6, H-7)
		if g.g(cx, cy) == 0: continue
		var ok := true
		for r in rooms:
			if absi(r.cx-cx) < 9 and absi(r.cy-cy) < 9: ok = false; break
		if not ok: continue
		g.disc(cx + .5, cy + .5, randf_range(2.5, 4.5))
		rooms.append({"x":cx-4,"y":cy-4,"w":8,"h":8,"cx":cx,"cy":cy})
	g.smooth(1, false)
	g.fill_small_islands(3)
	for r in rooms: g.s(r.cx, r.cy, 1)
	var s: Dictionary = rooms[0]
	for r in rooms:
		if r.cx < s.cx: s = r
	return _finish(g, rooms, s)

# ---------------------------------------------------------------- town (Rogue-camp-like, fixed layout)
static func gen_town() -> Dictionary:
	var W := 40; var H := 32
	var g := Grid.new(W, H)
	seed(7311)
	var n := vnoise(W, H, 6, 4242)
	var c := Vector2(19, 16)
	for y in range(2, H-2):
		for x in range(2, W-2):
			var dx := (x + .5 - c.x) / 14.5; var dy := (y + .5 - c.y) / 10.5
			if dx*dx + dy*dy + (n[y*W+x] - .5) * .55 < 1.0: g.s(x, y, 1)
	# east gate road out to the wilderness
	for x in range(30, W-1):
		for y in range(15, 18): g.s(x, y, 1); g.road[y*W+x] = 1
	g.smooth(1)
	# cobbled square around the fire + paths
	for y in H:
		for x in W:
			var dx := x + .5 - c.x; var dy := y + .5 - c.y
			if dx*dx/2.2 + dy*dy < 14 + (n[y*W+x] - .5)*10: g.road[y*W+x] = 1
	# tents, crates, logs as blocking decorations along the camp edge
	var props := [[9, 9, 72], [12, 7, 75], [26, 7, 73], [29, 10, 74], [10, 22, 99], [12, 24, 96], [27, 23, 100], [25, 25, 101],
		[7, 15, 97], [16, 6, 98], [22, 25, 108], [30, 21, 106]]
	for p in props:
		g.s(p[0], p[1], 0); g.deco[Vector2i(p[0], p[1])] = ["grass", p[2], 1.0]
	g.t[16*W + W-2] = 2   # exit east
	randomize()
	return {"W":W,"H":H,"t":g.t,"road":g.road,"deco":g.deco,"start":Vector2(19.5, 19.5),"stairs":Vector2(W-1.5, 16.5),"rooms":[]}

# ================================================================ 액트 1 야외 (원칙 실제 크기, 한 장으로 이어진 오픈맵)
## 1칸 = 원칙 2야드.  levels.txt 크기(타일 = 5야드): 야영지 56×40, 핏빛 황야·서리 평원 80×80, 잊힌 묘역 40×48
## 배치(서→동): 방랑자 야영지 | 핏빛 황야 | 서리 평원(북쪽에 잊힌 묘역).  지역 경계는 숲·바위 띠, 넓은 통로로 연결.
const PM := preload("res://scripts/pxmap.gd")
const PXW := preload("res://scripts/pxwet.gd")
const PXA := preload("res://scripts/pxash.gd")
const PXN := preload("res://scripts/pxsnow.gd")
const PXS := preload("res://scripts/pxsand.gd")
const A1_FIRE := Vector2(60, 218)
const A1_TOWN := Rect2i(42, 200, 36, 36)     # 야영지 자리(담 안쪽만 안전 지대)
const A1_ZONES := {
	1: Rect2i(0, 170, 140, 100),     # 방랑자 야영지 (안전 지대)
	2: Rect2i(140, 120, 200, 200),   # 핏빛 황야
	3: Rect2i(340, 120, 200, 200),   # 서리 평원
	17: Rect2i(390, 0, 100, 120),    # 잊힌 묘역
}
const A1_W := 540
const A1_H := 320

static func gen_act1() -> Dictionary:
	var W := A1_W; var H := A1_H
	var g := Grid.new(W, H)
	var zone := PackedByteArray(); zone.resize(W * H)
	var n1 := vnoise(W, H, 13, randi()); var n2 := vnoise(W, H, 5, randi()); var n3 := vnoise(W, H, 31, randi())
	# 1) 지역별 걸을 수 있는 땅: 가장자리는 들쭉날쭉한 숲, 안쪽은 숲·바위 군락
	for z in A1_ZONES:
		var r: Rect2i = A1_ZONES[z]
		for y in range(maxi(1, r.position.y), mini(H - 1, r.end.y)):
			for x in range(maxi(1, r.position.x), mini(W - 1, r.end.x)):
				var i := y * W + x
				var ex := minf(x - r.position.x, r.end.x - 1 - x) / 14.0
				var ey := minf(y - r.position.y, r.end.y - 1 - y) / 14.0
				var edge := minf(ex, ey) + (n3[i] - .5) * .9
				# 원칙: 지역 안쪽은 넓게 트인 땅, 숲·바위는 군데군데 덩어리로만
				var v := n1[i] * .7 + n2[i] * .3
				var open_k := .22 if z == 1 else (.2 if z == 17 else .24)
				if edge > .55 and v > open_k: g.t[i] = 1
				zone[i] = 2 if z == 1 and not A1_TOWN.has_point(Vector2i(x, y)) else z      # 원칙: 야영지 담 밖은 바로 핏빛 황야
	# 2) 지역 사이 통로 (원칙처럼 넓은 틈)
	var gate := func(a: Vector2, b: Vector2, r: float) -> void:
		var d := a.distance_to(b); var k := 0.0
		while k <= d:
			var p := a.lerp(b, k / maxf(d, .01))
			g.disc(p.x, p.y, r)
			k += 1.0
	var y12 := randf_range(200, 240); gate.call(Vector2(120, y12), Vector2(165, y12 + randf_range(-10, 10)), 7.5)
	var y23a := randf_range(150, 200); gate.call(Vector2(318, y23a), Vector2(362, y23a + randf_range(-8, 8)), 8.0)
	var y23b := randf_range(240, 290); gate.call(Vector2(318, y23b), Vector2(362, y23b + randf_range(-8, 8)), 6.5)
	var x317 := randf_range(415, 465); gate.call(Vector2(x317, 98), Vector2(x317 + randf_range(-6, 6), 142), 6.0)
	# 3) 길: 야영지 동문 → 핏빛 황야 → 서리 평원 → 동쪽 끝(돌무덤 들판 방향)
	var road_pts := [Vector2(77, 219.6), Vector2(140, y12), Vector2(240, randf_range(170, 270)), Vector2(340, y23a), Vector2(440, randf_range(170, 270)), Vector2(532, randf_range(190, 250))]
	var path: Array = []
	for i in road_pts.size() - 1:
		var a: Vector2 = road_pts[i]; var b: Vector2 = road_pts[i + 1]
		var d := a.distance_to(b); var k := 0.0
		var wob := randf() * 10.0
		while k <= d:
			var p := a.lerp(b, k / d)
			p += Vector2(-(b - a).y, (b - a).x).normalized() * sin(k * .045 + wob) * 9.0 * sin(PI * k / d)       # 끝점은 정확히(정문과 이어짐)
			g.disc(p.x, p.y, 4.2 + sin(k * .21) * 1.2)
			var rw := 2.1 + .4 * sin(k * .13 + wob)          # 폭이 넓어졌다 좁아짐
			for yy in range(int(p.y) - 3, int(p.y) + 4):
				for xx in range(int(p.x) - 3, int(p.x) + 4):
					if g.inb(xx, yy) and Vector2(xx + .5, yy + .5).distance_to(p) < rw: g.road[yy * W + xx] = 1
			path.append(p); k += 1.0
	g.smooth(2)
	g.fill_small_islands(7)
	# 4) 공터(몬스터 무리 자리) — 지역별
	var rooms: Array = []
	for z in [1, 2, 3, 17]:
		var r: Rect2i = A1_ZONES[z]
		var cnt := 0; var k := 0
		var want := 46 if z in [2, 3] else (14 if z == 17 else 12)
		while k < 6000 and cnt < want:
			k += 1
			var cx := randi_range(r.position.x + 10, r.end.x - 11); var cy := randi_range(r.position.y + 10, r.end.y - 11)
			if g.g(cx, cy) == 0: continue
			if z == 1 and A1_TOWN.grow(12).has_point(Vector2i(cx, cy)): continue
			var ok := true
			for o in rooms:
				if absi(o.cx - cx) < 14 and absi(o.cy - cy) < 14: ok = false; break
			if not ok: continue
			rooms.append({"x": cx - 6, "y": cy - 6, "w": 12, "h": 12, "cx": cx, "cy": cy, "z": 2 if z == 1 else z})      # 몬스터 무리 자리(구역 전체에 고르게, 공터를 파지 않음)
			cnt += 1
	# 5) 야영지(고정 배치)와 장면들: 길가 → 악의 굴·동굴 입구 → 들판
	var F := A1_FIRE; var m := PM.M.new(); m.g = g; var npcs: Array = []
	PM.town(m, F, npcs)
	for y in range(A1_TOWN.position.y, A1_TOWN.end.y):
		for x in range(A1_TOWN.position.x, A1_TOWN.end.x): zone[y * W + x] = 1
	PM.roadside(m, path, zone, W, A1_TOWN)
	var den: Dictionary = _edge_spot(g, zone, 2, A1_ZONES[2], Vector2(250, 150), m)          # 원칙: 악의 굴은 황야 안쪽 언덕에 뚫린 굴
	PM.cave(m, Vector2(den.cx + .5, den.cy + .5))
	var cave1: Dictionary = _edge_spot(g, zone, 3, A1_ZONES[3], Vector2(460, 150), m)
	PM.cave(m, Vector2(cave1.cx + .5, cave1.cy + .5))
	var crypts := PM.graveyard(m, rooms)
	PM.wild(m, rooms, path)
	# 6) 굴·묘역으로 갈라지는 오솔길과 팻말
	for c in [den, cave1]: _trail(g, m, path, Vector2(c.cx + 3.5, c.cy + 3.5))
	var fork := Vector2(x317, 142); var up := Vector2(x317, 96)
	_trail(g, m, path, fork); _trail(g, m, [up], fork, false); _trail(g, m, [up], Vector2(440, 58), false)
	for q in m.signs: if Vector2(q[2], q[3]).distance_to(fork) < 2: q[2] = 440.0; q[3] = 50.0; q.append(17)
	var wpr := Vector2.ZERO; var wbd := 1e9                    # 서리 벌판 화로는 길가에
	for i in range(8, path.size() - 8):
		var p: Vector2 = path[i]; var nn: Vector2 = (path[i + 4] - path[i - 4]).normalized().orthogonal() * (4.4 if i % 2 else -4.4); var c := (p + nn).floor() + Vector2(.5, .5)
		if zone[int(c.y) * W + int(c.x)] != 3 or not m.vacant(c.x, c.y, 2.4) or absf(c.x - 450) >= wbd: continue
		if m.signs.any(func(q): return Vector2(q[0], q[1]).distance_to(c) < 5): continue
		wbd = absf(c.x - 450); wpr = c
	if wpr != Vector2.ZERO:
		m.used.append([wpr.x, wpr.y, 2.4]); g.disc(wpr.x, wpr.y, 3.4); m.yards.append([wpr.x, wpr.y, 2.4, 5])
		for y in range(-2, 3): for x in range(-2, 3): m.clr[Vector2i(int(wpr.x) + x, int(wpr.y) + y)] = true
	# 7) 연결 확인 (야영지에서 닿지 않는 곳은 막음)
	var sx: int = int(F.x) - 3; var sy: int = int(F.y) + 3
	var dist := bfs(g.t, W, H, sx, sy)
	for i in g.t.size():
		if g.t[i] != 0 and dist[i] < 0: g.t[i] = 0
	rooms = rooms.filter(func(r): return dist[r.cy * W + r.cx] >= 0)
	# 8) 특수 지점: 악의 굴 입구(핏빛 황야), 서리 평원 웨이포인트, 동굴 입구, 묘역 중심, 동쪽 출구
	var pick_room := func(z: int, far_from: Vector2) -> Dictionary:
		var best: Dictionary = {}; var bd := -1.0
		for r in rooms:
			if r.z != z or not m.vacant(r.cx, r.cy, 1.0): continue
			var d := Vector2(r.cx, r.cy).distance_to(far_from) + randf() * 60
			if d > bd: bd = d; best = r
		return best
	var wp3: Dictionary = pick_room.call(3, Vector2(540, 120))
	var bg: Dictionary = {}
	for r in rooms:
		if r.z == 17 and (bg.is_empty() or Vector2(r.cx, r.cy).distance_to(Vector2(440, 50)) < Vector2(bg.cx, bg.cy).distance_to(Vector2(440, 50))): bg = r
	# 동쪽 끝 출구(돌무덤 들판 — 준비 중)
	var ex := Vector2i(532, int(road_pts[5].y))
	g.disc(ex.x, ex.y, 3)
	g.t[ex.y * W + ex.x] = 2
	return {"W": W, "H": H, "t": g.t, "road": g.road, "deco": g.deco, "zone": zone, "rooms": rooms,
		"start": Vector2(sx + .5, sy + .5), "fire": F, "portal": F + Vector2(4.4, -3.6), "stash": F + Vector2(0, -5.6), "npc_at": npcs, "path": path,
		"px": m.px, "pxb": m.pxb, "clr": m.clr, "yards": m.yards, "scenes": m.used,
		"town_wp": F + Vector2(6.3, 5.6), "stairs": Vector2(ex.x + .5, ex.y + .5), "entr": Vector2(sx + .5, sy + .5),
		"wpPos": wpr if wpr != Vector2.ZERO else Vector2(wp3.cx + .5, wp3.cy + .5), "signs": m.signs, "far": bg, "dist": dist,
		"crypts": crypts.filter(func(c): return dist[c.y * W + c.x] >= 0),
		"caves": [{"x": den.cx + .5, "y": den.cy + .5, "to": 8}, {"x": cave1.cx + .5, "y": cave1.cy + .5, "to": 9}],
		"raven": Vector2(bg.cx + .5, bg.cy + .5) if not bg.is_empty() else Vector2(440, 60)}

## 구역 가장자리 절벽(벽)에 붙은 걸을 수 있는 자리 — 동굴 입구용
static func _edge_spot(g: Grid, zone: PackedByteArray, z: int, r: Rect2i, near: Vector2, m = null) -> Dictionary:
	var best := Vector2i(-1, -1); var bd := 1e9
	for _i in 5000:
		var x := randi_range(r.position.x + 4, r.end.x - 5); var y := randi_range(r.position.y + 4, r.end.y - 5)
		var i := y * g.W + x
		if g.t[i] != 1 or zone[i] != z or g.road[i] != 0: continue
		if m != null and (not m.vacant(x + 1.0, y + 1.0, 6.0) or g.g(x - 2, y - 2) != 0 or g.g(x + 2, y + 2) == 0): continue      # 언덕이 뒤(위)에, 앞이 트인 자리
		var walls := 0
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				if g.g(x + dx, y + dy) == 0: walls += 1
		if walls < 5 or walls > 13: continue
		var d := Vector2(x, y).distance_to(near) + randf() * 40
		if d < bd: bd = d; best = Vector2i(x, y)
	if best.x < 0: best = Vector2i(r.get_center())
	return {"cx": best.x, "cy": best.y, "z": z}

## 악의 굴: 넓은 동굴 통로(7~9칸 = 14~18야드)와 큰 방들
static func gen_den() -> Dictionary:
	var W := 120; var H := 100
	var g := Grid.new(W, H)
	var rooms: Array = []
	var pts := []
	var p := Vector2(10, H / 2.0)
	pts.append(p)
	for i in 7:
		var q := Vector2(clampf(p.x + randf_range(10, 18), 10, W - 12), clampf(p.y + randf_range(-26, 26), 12, H - 12))
		if i == 6: q.x = W - 14
		pts.append(q); p = q
	# 곁가지
	for i in 4:
		var b: Vector2 = pts[randi_range(1, pts.size() - 2)]
		pts.append(Vector2(clampf(b.x + randf_range(-14, 14), 10, W - 12), clampf(b.y + randf_range(-30, 30), 10, H - 12)))
	var main_n := 8
	for i in pts.size():
		var c: Vector2 = pts[i]
		var rr := randf_range(7, 11) if i > 0 else 6.0
		for k in 6: g.disc(c.x + randf_range(-rr * .5, rr * .5), c.y + randf_range(-rr * .5, rr * .5), rr * randf_range(.55, .85))
		rooms.append({"x": int(c.x) - 6, "y": int(c.y) - 6, "w": 12, "h": 12, "cx": int(c.x), "cy": int(c.y)})
		var from: Vector2 = pts[i - 1] if i > 0 and i < main_n else (pts[0] if i == 0 else pts[randi_range(1, main_n - 2)])
		if i > 0:
			var d := from.distance_to(c); var k := 0.0
			while k <= d:
				var q := from.lerp(c, k / d) + Vector2(sin(k * .3) * 2.0, cos(k * .23) * 2.0)
				g.disc(q.x, q.y, randf_range(3.4, 4.6))
				k += 1.0
	# 동굴 벽 질감
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			if g.t[y * W + x] == 1 and randf() < .04: g.t[y * W + x] = 0
	g.smooth(2, false)
	g.fill_small_islands(4)
	for r in rooms: g.s(r.cx, r.cy, 1)
	var s: Dictionary = rooms[0]
	var res := _finish(g, rooms, s)
	res.zone_id = 8
	PM.den(g, res)
	return res

# ================================================================ 액트 1 나머지 야외 (3c 이후)
## 공통: 지역 사각형마다 들쭉날쭉한 숲 가장자리 + 숲·바위 군락, 지역 사이 통로, 굽은 길, 공터(몬스터 무리 자리)
class Out:
	var g: Grid
	var zone: PackedByteArray
	var rooms: Array = []
	var W: int
	var H: int

static func _out_base(W: int, H: int, zones: Dictionary, open_k := .40, dense := {}) -> Out:
	var o := Out.new(); o.W = W; o.H = H
	o.g = Grid.new(W, H); o.zone = PackedByteArray(); o.zone.resize(W * H)
	var n1 := vnoise(W, H, 13, randi()); var n2 := vnoise(W, H, 5, randi()); var n3 := vnoise(W, H, 31, randi())
	for z in zones:
		var r: Rect2i = zones[z]
		var ok: float = dense.get(z, open_k)
		for y in range(maxi(1, r.position.y), mini(H - 1, r.end.y)):
			for x in range(maxi(1, r.position.x), mini(W - 1, r.end.x)):
				var i := y * W + x
				var ex := minf(x - r.position.x, r.end.x - 1 - x) / 14.0
				var ey := minf(y - r.position.y, r.end.y - 1 - y) / 14.0
				var edge := minf(ex, ey) + (n3[i] - .5) * .9
				var v := n1[i] * .7 + n2[i] * .3
				if edge > .55 and v > ok * .58: o.g.t[i] = 1      # 원칙: 넓게 트인 땅, 숲·바위는 덩어리로만
				o.zone[i] = z
	var last := 0                                          # 구역 밖 테두리도 가장 가까운 구역으로(이름·그림이 끊기지 않게)
	for z in zones: last = z
	for i in W * H:
		if o.zone[i] == 0:
			var x := i % W; o.zone[i] = last
			for z in zones: if x < zones[z].end.x: o.zone[i] = z; break
	return o

static func _gate(g: Grid, a: Vector2, b: Vector2, r: float) -> void:
	var d := a.distance_to(b); var k := 0.0
	while k <= d:
		var p := a.lerp(b, k / maxf(d, .01)); g.disc(p.x, p.y, r); k += 1.0

static func _road(g: Grid, pts: Array, wide := 2.6, path := []) -> Array:
	var W := g.W
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var d := a.distance_to(b); var k := 0.0; var wob := randf() * 10.0
		while k <= d:
			var p := a.lerp(b, k / d) + Vector2(-(b - a).y, (b - a).x).normalized() * sin(k * .045 + wob) * 8.0 * sin(PI * k / d)   # 끝점은 정확히
			g.disc(p.x, p.y, wide + (sin(k * .21) * 1.2 if wide > 3 else 0.0)); path.append(p); var rw := 2.1 + .4 * sin(k * .13 + wob)
			for yy in range(int(p.y) - 3, int(p.y) + 4):
				for xx in range(int(p.x) - 3, int(p.x) + 4):
					if g.inb(xx, yy) and (Vector2(xx + .5, yy + .5).distance_to(p) < rw if wide > 3 else absi(xx - int(p.x)) < 2 and absi(yy - int(p.y)) < 2): g.road[yy * W + xx] = 1
			k += 1.0
	return path

static func _out_rooms(o: Out, zones: Dictionary, want: Dictionary) -> void:
	for z in want:
		var r: Rect2i = zones[z]
		var cnt := 0; var k := 0
		while k < 6000 and cnt < int(want[z]):
			k += 1
			var cx := randi_range(r.position.x + 10, r.end.x - 11); var cy := randi_range(r.position.y + 10, r.end.y - 11)
			if o.g.g(cx, cy) == 0: continue
			var ok := true
			for q in o.rooms:
				if absi(q.cx - cx) < 14 and absi(q.cy - cy) < 14: ok = false; break
			if not ok: continue
			o.g.disc(cx + .5, cy + .5, randf_range(4, 7))
			o.rooms.append({"x": cx - 6, "y": cy - 6, "w": 12, "h": 12, "cx": cx, "cy": cy, "z": z})
			cnt += 1

## 시작점에서 닿지 않는 곳은 막고, 남은 공터 중 조건에 맞는 것 하나 고르기
static func _out_finish(o: Out, sx: int, sy: int) -> PackedInt32Array:
	o.g.smooth(2); o.g.fill_small_islands(7)
	o.g.disc(sx + .5, sy + .5, 3.5)
	for q in o.rooms: o.g.disc(q.cx + .5, q.cy + .5, 3.0)
	var dist := bfs(o.g.t, o.W, o.H, sx, sy)
	for i in o.g.t.size():
		if o.g.t[i] != 0 and dist[i] < 0: o.g.t[i] = 0
	o.rooms = o.rooms.filter(func(r): return dist[r.cy * o.W + r.cx] >= 0)
	return dist

static func _pick(o: Out, z: int, near: Vector2, far := false, used := {}) -> Dictionary:
	var best: Dictionary = {}; var bd := 1e9
	for r in o.rooms:
		if r.z != z or used.has(r): continue
		var d := Vector2(r.cx, r.cy).distance_to(near) * (-1.0 if far else 1.0) + randf() * 30
		if d < bd: bd = d; best = r
	if best.is_empty():
		for r in o.rooms:
			if not used.has(r): best = r; break
	if best.is_empty(): best = {"cx": o.W / 2, "cy": o.H / 2, "z": z}
	used[best] = true
	return best

static func _out_dict(o: Out, dist: PackedInt32Array, start: Vector2) -> Dictionary:
	return {"W": o.W, "H": o.H, "t": o.g.t, "road": o.g.road, "deco": o.g.deco, "zone": o.zone, "rooms": o.rooms, "dist": dist,
		"start": start, "entr": start, "links": [], "wps": {}, "spots": {}}

## 링크(입구·출구·동굴) 하나: 타일 표시(2 출구 / 4 동굴 입구) + 링크 목록
static func _link(m: Dictionary, x: float, y: float, to: int, tile := 4) -> void:
	var g_t: PackedByteArray = m.t; var W: int = m.W
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var i := (int(y) + dy) * W + int(x) + dx
			if i >= 0 and i < g_t.size() and g_t[i] == 0 and absi(dx) + absi(dy) <= 3: g_t[i] = 1
	g_t[int(y) * W + int(x)] = tile
	m.links.append({"x": int(x) + .5, "y": int(y) + .5, "to": to})

## 굴 입구로 가는 오솔길: 가장 가까운 큰길에서 갈라져 나감. 갈림목에는 어디로 가는 길인지 적은 팻말(m.signs)
static func _trail(g: Grid, m, path: Array, q: Vector2, sign := true) -> void:
	var best: Vector2 = path[0]
	for p in path: if p.distance_to(q) < best.distance_to(q): best = p
	var d := q.distance_to(best); var k := 0.0
	while k <= d:
		var p := q.lerp(best, k / maxf(d, .01)) + Vector2(sin(k * .11), cos(k * .09)) * 3.0 * sin(PI * k / maxf(d, .01)); k += .5
		for yy in range(int(p.y) - 2, int(p.y) + 3):
			for xx in range(int(p.x) - 2, int(p.x) + 3):
				if m.pxb.has(Vector2i(xx, yy)): continue
				g.s(xx, yy, 1)
				if g.inb(xx, yy) and Vector2(xx + .5, yy + .5).distance_to(p) < 1.35: g.road[yy * g.W + xx] = 1
	if not sign or d < 9: return
	var dir := (q - best) / d; var nm := "signold" if m.ft.has("signold") else ("lampost" if m.ft.has("lampost") else "skulls")
	for o in [3.4, 4.6, 6.0]:
		for sd in [2.3, -2.3, 3.2, -3.2]:
			var c: Vector2 = best + dir * o + dir.orthogonal() * sd
			var ci := Vector2i(int(c.x), int(c.y))
			if g.inb(ci.x, ci.y) and not m.pxb.has(ci) and not m.clr.has(ci) and g.road[ci.y * g.W + ci.x] == 0:
				g.s(ci.x, ci.y, 1); m.put(ci.x + .5, ci.y + .5, nm); m.signs.append([ci.x + .5, ci.y + .5, q.x, q.y]); return

## 특별한 자리: 길에서 떨어지고, 이미 놓은 것과 겹치지 않는 공터
static func _site(o: Out, m, z: int, near: Vector2, r: float, path: Array) -> Vector2:
	var best := Vector2(-1, -1); var bd := 1e9
	for q in o.rooms:
		var c := Vector2(q.cx + .5, q.cy + .5)
		if q.z != z or not m.vacant(c.x, c.y, r) or not PM._off_road(path, c, r + 1.5) or c.x < r + 6 or c.y < r + 6 or c.x > o.W - r - 6 or c.y > o.H - r - 6: continue
		var d := c.distance_to(near) + randf() * 30
		if d < bd: bd = d; best = c
	return best if best.x > 0 else near
static func _wp(o: Out, m, res: Dictionary, id: int, path: Array, near: Vector2) -> void:
	var best: Vector2 = path[0]; var bd := 1e9                # 화로는 길가 빈 자리에
	for i in range(8, path.size() - 8):
		var p: Vector2 = path[i]; var nn: Vector2 = (path[i + 4] - path[i - 4]).normalized().orthogonal() * (3.6 if i % 2 else -3.6)
		if o.zone[int(p.y) * o.W + int(p.x)] != id or not m.vacant(p.x + nn.x, p.y + nn.y, 2.4): continue
		var d := p.distance_to(near)
		if d < bd: bd = d; best = p + nn
	best = best.floor() + Vector2(.5, .5); m.used.append([best.x, best.y, 2.4]); m.yards.append([best.x, best.y, 2.6, 5]); o.g.disc(best.x, best.y, 3.4)
	for y in range(-2, 3): for x in range(-2, 3): m.clr[Vector2i(int(best.x) + x, int(best.y) + y)] = true
	res.wps[id] = best

## 돌무더기 언덕 (4): 서쪽 = 서리 벌판, 길 동쪽 끝 = 숯장이 길, 가운데쯤 굴뚝돌 다섯(꺼지지 않는 마을로 가는 불문), 화로
static func gen_stony() -> Dictionary:
	var W := 230; var H := 220
	var zones := {4: Rect2i(20, 5, 205, 210)}
	var o := _out_base(W, H, zones, .40)
	var y0 := randf_range(80, 140); var y1 := randf_range(60, 160)
	_gate(o.g, Vector2(20, y0), Vector2(42, y0), 6.5)
	var path := _road(o.g, [Vector2(20, y0), Vector2(78, randf_range(60, 160)), Vector2(140, randf_range(60, 160)), Vector2(212, y1)], 4.2)
	_out_rooms(o, zones, {4: 52})
	var dist := _out_finish(o, 24, int(y0))
	var m := _out_dict(o, dist, Vector2(24.5, y0 + .5)); var M := PM.M.new("px_wild"); M.g = o.g
	M.used.append([24.0, y0, 7.0])
	var dt := PM.door(M, "d_tunnel", 212.5, floorf(y1) - 1.5)
	var c := _site(o, M, 4, Vector2(115, 110), 8.0, path); M.scene("gring", c.x, c.y); _trail(o.g, M, path, c + Vector2(0, 5)); m.spots.cairn = c
	_wp(o, M, m, 4, path, Vector2(80, y0))
	PM.land(o, M, path, m.start, m, "hill")
	_link(m, 20, y0, 0, 2); _link(m, dt.x, dt.y, 10)
	m.rooms = o.rooms.filter(func(r): return Vector2(r.cx, r.cy).distance_to(c) > 8)
	return m

## 그을린 숲 (5) · 검은 갈대늪 (6) · 바람 고개 (7) — 한 장으로 이어짐. 서쪽 = 숯장이 길 출구, 동쪽 끝 = 구휼원 앞길
static func gen_wood() -> Dictionary:
	var W := 636; var H := 220
	var zones := {5: Rect2i(18, 5, 192, 210), 6: Rect2i(210, 5, 200, 210), 7: Rect2i(410, 5, 205, 210)}
	var o := _out_base(W, H, zones, .40, {5: .46, 6: .37, 7: .40})   # 그을린 숲은 나무가 빽빽
	var y0 := randf_range(80, 140)
	var ya := randf_range(50, 170); var yb := randf_range(50, 170); var ye := randf_range(70, 150)
	_gate(o.g, Vector2(190, ya), Vector2(230, ya + randf_range(-8, 8)), 7.5)
	_gate(o.g, Vector2(390, yb), Vector2(430, yb + randf_range(-8, 8)), 7.5)
	var path := _road(o.g, [Vector2(25, y0), Vector2(110, randf_range(50, 170)), Vector2(210, ya), Vector2(310, randf_range(50, 170)), Vector2(410, yb), Vector2(510, randf_range(50, 170)), Vector2(612, ye)], 4.2)
	_out_rooms(o, zones, {5: 46, 6: 46, 7: 46})
	var dist := _out_finish(o, 28, int(y0))
	var m := _out_dict(o, dist, Vector2(28.5, floorf(y0) + .5)); var M := PM.M.new("px_wild"); M.g = o.g
	var dt := PM.door(M, "d_tunnel~", 24.5, floorf(y0) + .5)
	M.used.append([612.0, ye, 6.0]); o.g.disc(610, ye, 4)
	var tree := _site(o, M, 5, Vector2(110, 110), 7.0, path); M.scene("tablet", tree.x, tree.y); m.spots.tree = tree - Vector2(0, .5)
	for yy in range(-2, 1): for xx in range(-1, 2): var k := Vector2i(int(tree.x) + xx, int(tree.y) - 1 + yy); M.g.s(k.x, k.y, 0); M.pxb[k] = true; M.clr[k] = true      # 큰 고목 밑동
	var hole := _site(o, M, 6, Vector2(310, 20), 6.0, path); var dw := PM.door(M, "d_well", hole.x, hole.y)
	var tower := _site(o, M, 6, Vector2(390, 200), 7.6, path); var dto := PM.door(M, "d_tower", tower.x, tower.y); m.spots.tower = tower
	var pit := _site(o, M, 7, Vector2(510, 20), 5.6, path); var dp := PM.door(M, "d_mine", pit.x, pit.y)
	for q in [tree + Vector2(0, 5), dw + Vector2(0, 2), dto + Vector2(0, 3), dp + Vector2(0, 2)]: _trail(o.g, M, path, q)
	_wp(o, M, m, 5, path, Vector2(80, y0)); _wp(o, M, m, 6, path, Vector2(240, ya))
	PM.land(o, M, path, m.start, m, "wood")
	_link(m, dt.x, dt.y, 10); _link(m, 612, ye, 27, 2)
	_link(m, dw.x, dw.y, 11); _link(m, dto.x, dto.y, 21); _link(m, dp.x, dp.y, 12)
	return m

## 수도원 정문 (26, 좁고 긴 길) + 바깥 회랑 (27, 넓은 돌 마당)
static func gen_cloister() -> Dictionary:
	var W := 326; var H := 130
	var zones := {26: Rect2i(18, 40, 162, 50), 27: Rect2i(176, 14, 134, 102)}
	var o := _out_base(W, H, zones, .30, {26: .30, 27: .16})
	var y0 := 65.0
	_gate(o.g, Vector2(164, 65), Vector2(194, 65), 8.0)
	var path := _road(o.g, [Vector2(20, y0), Vector2(100, 65), Vector2(180, 65), Vector2(236, 65), Vector2(284, 56)], 4.2)
	_out_rooms(o, zones, {26: 8, 27: 16})
	var dist := _out_finish(o, 24, int(y0))
	var m := _out_dict(o, dist, Vector2(24.5, y0 + .5)); var M := PM.M.new("px_wild"); M.g = o.g
	M.used.append([24.0, y0, 6.0])
	var dt := PM.door(M, "d_abbey", 284.5, 48.5)
	_wp(o, M, m, 27, path, Vector2(206, 65))
	PM.land(o, M, path, m.start, m, "abbey")
	_link(m, 20, y0, 5, 2); _link(m, dt.x, dt.y, 28)
	return m

## 꺼지지 않는 마을 (38): 남쪽 어귀(붉은 불문) → 큰길 → 우리가 놓인 가운데 마당 → 북쪽 끝 이장네. 집은 길을 보고 늘어섬
static func gen_burning() -> Dictionary:
	var W := 110; var H := 134
	var zones := {38: Rect2i(3, 3, 104, 114)}
	var o := _out_base(W, H, zones, .26)
	var path := _road(o.g, [Vector2(55, 113), Vector2(55, 84), Vector2(55, 56), Vector2(55, 20)], 4.4)
	var p2 := _road(o.g, [Vector2(14, 84), Vector2(55, 84), Vector2(96, 84)], 3.6); var p3 := _road(o.g, [Vector2(14, 44), Vector2(55, 44), Vector2(96, 44)], 3.6)
	_out_rooms(o, zones, {38: 14})
	var dist := _out_finish(o, 55, 110)
	var m := _out_dict(o, dist, Vector2(55.5, 108.5)); var M := PM.M.new("px_wild"); M.g = o.g
	M.used.append([55.0, 111.0, 5.0])
	M.scene("vend", 55.5, 17.5); M.scene("vsq", 55.5, 62.5)
	o.g.disc(55.5, 62.5, 5.0)
	PM.village(M, 55.5, [84.0, 44.0], 16.0, 95.0, 28.0, 104.0, [])
	PM.land(o, M, path + p2 + p3, m.start, m, "fire")
	m.spots.cage = Vector2(55.5, 63.5); m.spots.mayor = Vector2(55.5, 19.5)
	m.portal_back = Vector2(55.5, 112.5)
	return m

## 동굴형 (지하 통로·동굴·구멍·구덩이): 악의 굴과 같은 방식, 크기만 다름
static func gen_cave2(W: int, H: int, nodes: int, zid: int) -> Dictionary:
	var g := Grid.new(W, H)
	var rooms: Array = []
	var pts := [Vector2(10, H / 2.0)]
	var p: Vector2 = pts[0]
	for i in nodes - 1:
		var q := Vector2(clampf(p.x + randf_range(10, 18), 10, W - 12), clampf(p.y + randf_range(-26, 26), 12, H - 12))
		if i == nodes - 2: q.x = W - 14
		pts.append(q); p = q
	var main_n := pts.size()
	for i in maxi(1, nodes / 2): pts.append(Vector2(clampf(pts[randi_range(0, main_n - 1)].x + randf_range(-14, 14), 10, W - 12), clampf(pts[randi_range(0, main_n - 1)].y + randf_range(-30, 30), 10, H - 12)))
	for i in pts.size():
		var c: Vector2 = pts[i]
		var rr := randf_range(6, 10) if i > 0 else 6.0
		for k in 6: g.disc(c.x + randf_range(-rr * .5, rr * .5), c.y + randf_range(-rr * .5, rr * .5), rr * randf_range(.55, .85))
		rooms.append({"x": int(c.x) - 6, "y": int(c.y) - 6, "w": 12, "h": 12, "cx": int(c.x), "cy": int(c.y)})
		if i > 0:
			var from: Vector2 = pts[i - 1] if i < main_n else pts[randi_range(0, main_n - 1)]
			var d := from.distance_to(c); var k := 0.0
			while k <= d:
				var q := from.lerp(c, k / d) + Vector2(sin(k * .3) * 2.0, cos(k * .23) * 2.0)
				g.disc(q.x, q.y, randf_range(3.2, 4.4)); k += 1.0
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			if g.t[y * W + x] == 1 and randf() < .04: g.t[y * W + x] = 0
	g.smooth(2, false); g.fill_small_islands(4)
	for r in rooms: g.s(r.cx, r.cy, 1)
	var res := _finish(g, rooms, rooms[0])
	res.zone_id = zid
	var th: String = {9: "ice", 13: "ice", 10: "char", 14: "char", 11: "well", 15: "well", 12: "pit", 16: "pit", 39: "iron", 62: "worm", 63: "worm", 64: "worm", 84: "web", 85: "web", 86: "bog", 87: "bog", 90: "bog", 173: "snow", 174: "snow", 179: "ice5", 180: "ice5", 184: "ice5", 185: "ice5", 149: "glass", 150: "glass", 157: "lava", 158: "lava"}.get(zid, "")
	if th != "": PM.den(g, res, th, zid < 13 or zid in [62, 63, 86, 87, 149, 157, 173, 179, 184], zid == 10)
	return res

# ================================================================ 액트 2 (사막)

## 모래항구 사하르(40) · 마른 돌밭(41) · 금 간 언덕(42) — 한 장으로 이어짐
static func gen_act2a() -> Dictionary:
	var W := 560; var H := 230
	var zones := {40: Rect2i(18, 50, 100, 100), 41: Rect2i(118, 10, 212, 205), 42: Rect2i(330, 10, 212, 205)}
	var o := _out_base(W, H, zones, .40, {40: .99})
	var F := Vector2(74, 112); var M := PM.M.new("px_sand"); M.g = o.g
	var yA := randf_range(55, 165); var yB := randf_range(50, 150); var ye := randf_range(60, 160)
	_gate(o.g, Vector2(102, 112), Vector2(140, 112), 6.0)
	_gate(o.g, Vector2(312, yA), Vector2(350, yA + randf_range(-8, 8)), 7.5)
	var path := _road(o.g, [Vector2(104, 112.5), Vector2(220, yB), Vector2(330, yA), Vector2(430, randf_range(50, 165)), Vector2(536, ye)], 4.2)
	_out_rooms(o, zones, {41: 48, 42: 48})
	var t := PXS.port(M, o, F)
	var dist := _out_finish(o, int(t.start.x), int(t.start.y))
	var m := _out_dict(o, dist, t.start)
	m.fire = t.fire; m.portal = t.portal; m.desert = true; m.npc_pos = t; m.sea = t.sea
	M.used.append([536.0, ye, 6.0])
	var tm := _site(o, M, 41, Vector2(220, 20), 6.8, path); var dt := PM.door(M, "d_tomb", tm.x, tm.y)
	var hl := _site(o, M, 42, Vector2(470, 20), 8.0, path); var dh := PM.door(M, "d_hall", hl.x, hl.y)
	for q in [dt + Vector2(0, 3), dh + Vector2(0, 3)]: _trail(o.g, M, path, q)
	_wp(o, M, m, 42, path, Vector2(360, yA)); m.wps[40] = t.town_wp
	PM.land(o, M, path, t.start, m, "port")
	_link(m, t.sewer.x, t.sewer.y, 47); _link(m, dt.x, dt.y, 55); _link(m, dh.x, dh.y, 56)
	_link(m, 536, ye, 43, 2)
	return m

## 일곱 문 골짜기(46): 서쪽 끝이 뜬 서고에서 내려온 자리. 골짜기 길 양옆으로 왕의 무덤 일곱
static func gen_act2c() -> Dictionary:
	var W := 300; var H := 200
	var zones := {46: Rect2i(18, 14, 264, 172)}
	var o := _out_base(W, H, zones, .40)
	var y0 := randf_range(80, 120)
	var path := _road(o.g, [Vector2(30, y0), Vector2(90, randf_range(70, 130)), Vector2(150, randf_range(70, 130)), Vector2(210, randf_range(70, 130)), Vector2(262, randf_range(80, 120))], 4.4)
	_out_rooms(o, zones, {46: 44})
	var dist := _out_finish(o, 32, int(y0))
	var m := _out_dict(o, dist, Vector2(32.5, floorf(y0) + .5)); m.desert = true; var M := PM.M.new("px_sand"); M.g = o.g
	M.used.append([32.0, y0, 7.0]); o.g.disc(32, y0, 5.0); m.portal_back = Vector2(29.5, floorf(y0) - .5)
	var spots := [[74, 44], [112, 156], [150, 42], [188, 156], [226, 44], [262, 150], [258, 98]]; var ds := []
	for i in 7:
		var c := Vector2(spots[i][0] + randf_range(-8, 8), spots[i][1] + randf_range(-6, 6)).floor() + Vector2(.5, .5)
		var tr := 0
		while tr < 40 and not PM._off_road(path, c, 10.0): c.y += 1.5 if c.y > 98 else -1.5; tr += 1
		c.y = clampf(c.y, 24, H - 30); o.g.disc(c.x, c.y + 2, 9.0)
		var d := PM.door(M, "d_king", c.x, c.y); ds.append(d); M.put(c.x - 2.6, c.y + 4.6, "stele%d" % i)      # 문마다 다른 표시를 새긴 비석
		_trail(o.g, M, path, d + Vector2(0, 5))
	_wp(o, M, m, 46, path, Vector2(56, y0))
	PM.land(o, M, path, m.start, m, "kings")
	for i in 7: _link(m, ds[i].x, ds[i].y, 66 + i)
	return m

## 뜬 서고(74): 허공에 뜬 네모 바닥들. 가운데에서 네 갈래로 뻗고, 갈래 하나의 끝에 우두머리
static func gen_library() -> Dictionary:
	var W := 160; var H := 160; var g: Grid; var rooms := []; var c0 := {}; var best := []
	for t in 12:                                           # 갈래가 잘 뻗은 판을 고름
		g = Grid.new(W, H); rooms = []; var plats := []; var brid := []
		var plat := func(cx: int, cy: int, w: int, h: int) -> Dictionary:
			var r := {"x": cx - w / 2, "y": cy - h / 2, "w": w, "h": h, "cx": cx, "cy": cy}
			for y in range(r.y, r.y + h): for x in range(r.x, r.x + w): g.s(x, y, 1)
			rooms.append(r); plats.append(Rect2i(r.x, r.y, w, h)); return r
		c0 = plat.call(80, 80, 14, 14)
		for a in 4:
			var dir: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][a]; var cur := Vector2i(80, 80); var from: Rect2i = plats[0]; var n := 0
			for tries in 80:
				if n >= 5: break
				var side := Vector2i(dir.y, dir.x) if randf() < .5 else -Vector2i(dir.y, dir.x)
				var d := dir if n == 0 or randf() < .45 else side
				var w := randi_range(9, 13); var h := randi_range(9, 13); var gap := randi_range(8, 11)
				var nx := cur + d * (gap + (from.size.x if d.x else from.size.y) / 2 + (w if d.x else h) / 2)
				var rc := Rect2i(nx.x - w / 2, nx.y - h / 2, w, h)
				if rc.position.x < 6 or rc.position.y < 6 or rc.end.x > W - 6 or rc.end.y > H - 6: continue
				var ln := Rect2i(cur, Vector2i.ONE).merge(Rect2i(nx, Vector2i.ONE)).grow(1)
				if plats.any(func(q): return q.grow(5).intersects(rc)) or brid.any(func(q): return q.grow(5).intersects(rc)) or plats.any(func(q): return q != from and q.grow(4).intersects(ln)): continue
				var p := cur
				while p != nx:
					for k in range(-1, 2): g.s(p.x + (k if d.x == 0 else 0), p.y + (k if d.x != 0 else 0), 1)
					p += d
				plat.call(nx.x, nx.y, w, h); brid.append(Rect2i(ln)); cur = nx; from = rc; n += 1
		if best.is_empty() or rooms.size() > best[0].size(): best = [rooms, g, c0]
		if rooms.size() >= 17: break
	rooms = best[0]; g = best[1]; c0 = best[2]
	var res := _finish(g, rooms, c0)
	res.entr = Vector2(80.5, 80.5); res.start = Vector2(82.5, 82.5); res.zone_id = 74
	for i in res.t.size(): if res.t[i] == 3: res.t[i] = 1
	PM.hall(g, res, 74, false); return res

## 잠긴 방(73): 앞방 하나와 왕의 큰 방
static func gen_kinghall() -> Dictionary:
	var g := Grid.new(52, 44); var rooms := [{"x": 5, "y": 18, "w": 8, "h": 8, "cx": 9, "cy": 22}, {"x": 22, "y": 9, "w": 24, "h": 24, "cx": 34, "cy": 21}]
	for r in rooms: for y in range(r.y, r.y + r.h): for x in range(r.x, r.x + r.w): g.s(x, y, 1)
	for x in range(12, 23): for y in range(20, 24): g.s(x, y, 1)
	var res := _finish(g, rooms, rooms[0]); res.zone_id = 73; PM.hall(g, res, 73, false); return res

## 먼 샘터(43) · 모래에 묻힌 도시(44) · 비늘 골짜기(45, 북쪽)
static func gen_act2b() -> Dictionary:
	var W := 450; var H := 320
	var zones := {43: Rect2i(18, 95, 200, 210), 44: Rect2i(218, 95, 214, 210), 45: Rect2i(262, 16, 96, 82)}
	var o := _out_base(W, H, zones, .40, {45: .36})
	for y in range(0, 95): for x in W: o.zone[y * W + x] = 45 if x > 236 and x < 384 else (43 if x <= 236 else 44)
	var y0 := randf_range(150, 240); var ya := randf_range(145, 250)
	_gate(o.g, Vector2(200, ya), Vector2(238, ya + randf_range(-8, 8)), 7.5)
	var path := _road(o.g, [Vector2(24, y0), Vector2(120, randf_range(145, 250)), Vector2(218, ya), Vector2(320, randf_range(150, 250)), Vector2(408, randf_range(150, 250))], 4.2)
	_gate(o.g, Vector2(310, 84), Vector2(310, 112), 6.0)
	var p2 := _road(o.g, [Vector2(310, 40), Vector2(310, 98), Vector2(316, 190)], 3.6)
	_out_rooms(o, zones, {43: 48, 44: 48, 45: 8})
	var dist := _out_finish(o, 28, int(y0))
	var m := _out_dict(o, dist, Vector2(28.5, y0 + .5)); m.desert = true; var M := PM.M.new("px_sand"); M.g = o.g; var all := path + p2
	M.used.append([24.0, y0, 6.0])
	var sn := Vector2(306, 32); var ds := PM.door(M, "d_snake", sn.x, sn.y); o.g.disc(311, 40, 4.0)
	var wm := _site(o, M, 43, Vector2(120, 290), 7.0, all); var dw := PM.door(M, "d_worm", wm.x, wm.y)
	var cl := _site(o, M, 44, Vector2(410, 285), 6.4, all); var dc := PM.door(M, "d_cellar", cl.x, cl.y)
	for q in [dw + Vector2(0, 3), dc + Vector2(0, 3)]: _trail(o.g, M, all, q)
	_wp(o, M, m, 43, path, Vector2(70, y0)); _wp(o, M, m, 44, path, Vector2(250, ya))
	PM.land(o, M, all, m.start, m, "dune")
	_link(m, 24, y0, 40, 2); _link(m, dw.x, dw.y, 62); _link(m, dc.x, dc.y, 65); _link(m, ds.x, ds.y, 58)
	return m

# ================================================================ 액트 3 (비 오는 밀림과 나루)

## 젖은 나루(75) · 거미줄 숲(76) · 큰 진창(77)
static func gen_act3a() -> Dictionary:
	var W := 560; var H := 230
	var zones := {75: Rect2i(18, 50, 100, 100), 76: Rect2i(118, 10, 212, 205), 77: Rect2i(330, 10, 212, 205)}
	var o := _out_base(W, H, zones, .42, {75: .99, 76: .49, 77: .39})
	var F := Vector2(74, 112); var M := PM.M.new("px_wet"); M.g = o.g
	var yA := randf_range(55, 165); var yB := randf_range(50, 150); var ye := randf_range(60, 160)
	_gate(o.g, Vector2(100, 112), Vector2(140, 112), 6.0); _gate(o.g, Vector2(312, yA), Vector2(350, yA + randf_range(-8, 8)), 7.5)
	var path := _road(o.g, [Vector2(102, 112.5), Vector2(220, yB), Vector2(330, yA), Vector2(430, randf_range(50, 165)), Vector2(536, ye)], 4.2)
	_out_rooms(o, zones, {76: 38, 77: 42})
	var t := PXW.harbor(M, o, F)
	var dist := _out_finish(o, int(t.start.x), int(t.start.y))
	var m := _out_dict(o, dist, t.start); m.fire = t.fire; m.portal = t.portal; m.npc_pos = t; m.sea = t.sea
	M.used.append([536.0, ye, 6.0])
	var a := _site(o, M, 76, Vector2(200, 20), 7.0, path); var da := PM.door(M, "d_web", a.x, a.y)
	var b := _site(o, M, 76, Vector2(280, 200), 7.8, path); var db := PM.door(M, "d_queen3", b.x, b.y)
	var c := _site(o, M, 77, Vector2(450, 20), 6.4, path); var dc := PM.door(M, "d_bog", c.x, c.y)
	for q in [da, db, dc]: _trail(o.g, M, path, q + Vector2(0, 3))
	_wp(o, M, m, 76, path, Vector2(180, yB)); _wp(o, M, m, 77, path, Vector2(370, yA)); m.wps[75] = t.town_wp
	PM.land(o, M, path, t.start, m, "wet1")
	_link(m, da.x, da.y, 84); _link(m, db.x, db.y, 85); _link(m, dc.x, dc.y, 86); _link(m, 536, ye, 78, 2)
	return m

## 믿음의 계단 맨 밑(102): 긴 절 홀을 지나 사제의 자리로
static func gen_faithhall() -> Dictionary:
	var g := Grid.new(80, 48); var rooms := [{"x": 5, "y": 19, "w": 9, "h": 9, "cx": 9, "cy": 23}, {"x": 18, "y": 15, "w": 27, "h": 17, "cx": 31, "cy": 23}, {"x": 26, "y": 3, "w": 10, "h": 9, "cx": 31, "cy": 7}, {"x": 26, "y": 35, "w": 10, "h": 9, "cx": 31, "cy": 39}, {"x": 50, "y": 12, "w": 24, "h": 23, "cx": 62, "cy": 22}]
	for r in rooms: for y in range(r.y, r.y + r.h): for x in range(r.x, r.x + r.w): g.s(x, y, 1)
	for q in [[13, 19, 21, 26], [43, 51, 20, 27], [29, 33, 11, 16], [29, 33, 31, 36]]: for x in range(q[0], q[1]): for y in range(q[2], q[3]): g.s(x, y, 1)
	for x in range(21, 44, 5): for y in [18, 28]: g.s(x, y, 0)                       # 홀 기둥
	for x in [53, 71]: g.s(x, 16, 0); g.s(x, 30, 0)
	var res := _finish(g, rooms, rooms[0]); res.zone_id = 102; res.far = rooms[4]; PM.hall(g, res, 102, false); return res

## 난쟁이 밀림(78) · 아랫나루(79) · 나루 장터(80)
static func gen_act3b() -> Dictionary:
	var W := 660; var H := 220
	var zones := {78: Rect2i(18, 5, 212, 210), 79: Rect2i(230, 5, 200, 210), 80: Rect2i(430, 5, 212, 210)}
	var o := _out_base(W, H, zones, .40, {78: .48, 79: .34, 80: .33})
	var y0 := randf_range(80, 140); var ya := randf_range(55, 165); var yb := randf_range(55, 165); var ye := randf_range(70, 150)
	_gate(o.g, Vector2(212, ya), Vector2(250, ya + randf_range(-8, 8)), 7.5); _gate(o.g, Vector2(412, yb), Vector2(450, yb + randf_range(-8, 8)), 8.0)
	var path := _road(o.g, [Vector2(24, y0), Vector2(120, randf_range(50, 170)), Vector2(230, ya), Vector2(330, randf_range(50, 170)), Vector2(430, yb), Vector2(530, randf_range(50, 170)), Vector2(636, ye)], 4.4)
	_out_rooms(o, zones, {78: 40, 79: 44, 80: 44})
	var dist := _out_finish(o, 28, int(y0))
	var m := _out_dict(o, dist, Vector2(28.5, floorf(y0) + .5)); var M := PM.M.new("px_wet"); M.g = o.g
	M.used.append([24.0, y0, 6.0]); M.used.append([636.0, ye, 6.0])
	var ds := []
	for q in [[78, 120, 20, 7.0, "d_doll", 88], [80, 480, 200, 6.4, "d_drain", 92], [80, 500, 20, 7.2, "d_temple", 94], [80, 600, 190, 7.2, "d_temple", 95]]:
		var c := _site(o, M, q[0], Vector2(q[1], q[2]), q[3], path); var d := PM.door(M, q[4], c.x, c.y); ds.append([d, q[5]]); _trail(o.g, M, path, d + Vector2(0, 3))
	var sd := _site(o, M, 78, Vector2(170, 190), 6.2, path); M.scene("sotden", sd.x, sd.y); m.spots = {"sotdae": sd + Vector2(0, -1.2)}
	_wp(o, M, m, 78, path, Vector2(70, y0)); _wp(o, M, m, 79, path, Vector2(270, ya)); _wp(o, M, m, 80, path, Vector2(470, yb))
	PM.land(o, M, path, m.start, m, "wet2")
	_link(m, 24, y0, 75, 2); for q in ds: _link(m, q[0].x, q[0].y, q[1])
	_link(m, 636, ye, 81, 2); return m

## 윗나루(81) · 나루 둑길(82, 양옆이 바다인 좁은 둑) · 닫힌 사당(83)
static func gen_act3c() -> Dictionary:
	var W := 480; var H := 210
	var zones := {81: Rect2i(18, 5, 192, 200), 82: Rect2i(210, 66, 130, 76), 83: Rect2i(340, 45, 122, 120)}
	var o := _out_base(W, H, zones, .34, {82: .20, 83: .26})
	var y0 := randf_range(80, 130)
	_gate(o.g, Vector2(192, 104), Vector2(230, 104), 8.0); _gate(o.g, Vector2(322, 104), Vector2(360, 104), 8.0)
	var path := _road(o.g, [Vector2(24, y0), Vector2(110, randf_range(60, 150)), Vector2(210, 104), Vector2(275, 104), Vector2(340, 104), Vector2(404, 110)], 4.6)
	_out_rooms(o, zones, {81: 44, 82: 12, 83: 16})
	var edge := func(x: int) -> Vector2i:                   # 둑의 위·아래 물가 (절이 선 곳만 물 쪽으로 불룩)
		var w := sin(x * .17) * 2.0 + sin(x * .05 + 1.0) * 3.0; var fade := maxi(0, maxi(214 - x, x - 336)) * 5
		return Vector2i(int(87 - w - 20 * exp(-pow((x - 252) / 13.0, 2))) - fade, int(121 + w + 20 * exp(-pow((x - 300) / 13.0, 2))) + fade)
	for x in range(212, 338): 
		var e: Vector2i = edge.call(x)
		for y in range(e.x + 3, e.y - 2): o.g.s(x, y, 1)
	var dist := _out_finish(o, 28, int(y0))
	var m := _out_dict(o, dist, Vector2(28.5, floorf(y0) + .5)); var M := PM.M.new("px_wet"); M.g = o.g
	var sea := []                                           # 둑 위아래 바다: [x, 시작 y, 끝 y]
	for x in range(206, 346):
		var e: Vector2i = edge.call(x); sea.append([x, 0, maxi(0, e.x)]); sea.append([x, mini(H, e.y), H])
		for y in H: if y < e.x or y >= e.y: var k := Vector2i(x, y); o.g.s(x, y, 0); M.pxb[k] = true; M.clr[k] = true
	m.sea = sea
	M.used.append([24.0, y0, 6.0]); var ds := []
	var sh := PM.door(M, "d_shrine", 420.5, 92.5); o.g.disc(420, 102, 9.0); ds.append([sh, 100]); _trail(o.g, M, path, sh + Vector2(0, 5))
	for q in [[81, 90, 20, "d_temple", 96], [81, 150, 190, "d_temple", 97], [82, 252.5, 78.5, "d_temple", 98], [82, 300.5, 128.5, "d_temple", 99]]:
		var c: Vector2 = _site(o, M, q[0], Vector2(q[1], q[2]), 7.2, path) if q[0] == 81 else Vector2(q[1], q[2]); var d := PM.door(M, q[3], c.x, c.y); ds.append([d, q[4]]); _trail(o.g, M, path, d + Vector2(0, 3))
	m.spots = {"bell": sh + Vector2(-3.6, 3.2), "council": sh + Vector2(1.0, 8.0)}
	_wp(o, M, m, 81, path, Vector2(70, y0)); _wp(o, M, m, 83, path, Vector2(366, 104))
	PM.land(o, M, path, m.start, m, "wet3")
	_link(m, 24, y0, 78, 2); for q in ds: _link(m, q[0].x, q[0].y, q[1])
	return m

# ================================================================ 액트 4 (재의 땅)

## 재의 요새(103) · 재의 벌판(104) · 한숨 벌판(105)
static func gen_act4a() -> Dictionary:
	var W := 580; var H := 230
	var zones := {103: Rect2i(18, 50, 100, 100), 104: Rect2i(118, 10, 222, 205), 105: Rect2i(340, 10, 222, 205)}
	var o := _out_base(W, H, zones, .40, {103: .99, 104: .36, 105: .34})
	var F := Vector2(74, 112); var M := PM.M.new("px_ash"); M.g = o.g
	var yA := randf_range(55, 165); var yB := randf_range(50, 150); var ye := randf_range(60, 160)
	_gate(o.g, Vector2(100, 112), Vector2(140, 112), 6.0); _gate(o.g, Vector2(322, yA), Vector2(360, yA + randf_range(-8, 8)), 7.5)
	var path := _road(o.g, [Vector2(102, 112.5), Vector2(225, yB), Vector2(340, yA), Vector2(445, randf_range(50, 165)), Vector2(556, ye)], 4.2)
	_out_rooms(o, zones, {104: 42, 105: 42})
	var t := PXA.fort(M, o, F)
	var dist := _out_finish(o, int(t.start.x), int(t.start.y))
	var m := _out_dict(o, dist, t.start); m.fire = t.fire; m.portal = t.portal; m.npc_pos = t
	M.used.append([556.0, ye, 6.0])
	var a := _site(o, M, 104, Vector2(210, 20), 6.6, path); var da := PM.door(M, "d_trench", a.x, a.y)
	var b := _site(o, M, 105, Vector2(410, 200), 6.6, path); var db := PM.door(M, "d_trench", b.x, b.y)
	var c := _site(o, M, 105, Vector2(480, 20), 7.4, path); var dc := PM.door(M, "d_sigh", c.x, c.y)
	for q in [da, db, dc]: _trail(o.g, M, path, q + Vector2(0, 3))
	_wp(o, M, m, 104, path, Vector2(185, yB)); _wp(o, M, m, 105, path, Vector2(380, yA)); m.wps[103] = t.town_wp
	PM.land(o, M, path, t.start, m, "ash1")
	_link(m, da.x, da.y, 143); _link(m, db.x, db.y, 145); _link(m, dc.x, dc.y, 146); _link(m, 556, ye, 140, 2)
	return m

## 검은 유리 벌판(140) · 뼈다리 협곡(141) · 벌 받는 도시(106)
static func gen_act4b() -> Dictionary:
	var W := 680; var H := 220
	var zones := {140: Rect2i(18, 5, 212, 210), 141: Rect2i(230, 5, 200, 210), 106: Rect2i(430, 5, 232, 210)}
	var o := _out_base(W, H, zones, .38, {140: .40, 141: .44, 106: .30})
	var y0 := randf_range(80, 140); var ya := randf_range(55, 165); var yb := randf_range(55, 165); var ye := randf_range(70, 150)
	_gate(o.g, Vector2(212, ya), Vector2(250, ya + randf_range(-8, 8)), 7.0); _gate(o.g, Vector2(412, yb), Vector2(450, yb + randf_range(-8, 8)), 8.0)
	var path := _road(o.g, [Vector2(24, y0), Vector2(120, randf_range(50, 170)), Vector2(230, ya), Vector2(330, randf_range(50, 170)), Vector2(430, yb), Vector2(540, randf_range(50, 170)), Vector2(656, ye)], 4.4)
	_out_rooms(o, zones, {140: 42, 141: 40, 106: 46})
	var dist := _out_finish(o, 28, int(y0))
	var m := _out_dict(o, dist, Vector2(28.5, floorf(y0) + .5)); var M := PM.M.new("px_ash"); M.g = o.g
	M.used.append([24.0, y0, 6.0]); M.used.append([656.0, ye, 7.0])
	var ds := []
	for q in [[106, 560, 20, 9.4, "d_court", 153], [140, 130, 20, 7.0, "d_glass", 149], [141, 330, 200, 7.2, "d_bone", 151], [106, 500, 200, 7.2, "d_forge4", 156]]:
		var c := _site(o, M, q[0], Vector2(q[1], q[2]), q[3], path); var d := PM.door(M, q[4], c.x, c.y); ds.append([d, q[5]]); _trail(o.g, M, path, d + Vector2(0, 3))
	_wp(o, M, m, 140, path, Vector2(70, y0)); _wp(o, M, m, 141, path, Vector2(270, ya)); _wp(o, M, m, 106, path, Vector2(470, yb))
	PM.land(o, M, path, m.start, m, "ash2")
	_link(m, 24, y0, 103, 2); for q in ds: _link(m, q[0].x, q[0].y, q[1])
	_link(m, 656, ye, 107, 2); return m

## 불의 강(107) · 식은 둑(142, 양옆이 용암인 좁은 둑) · 마지막 화로터(108)
static func gen_act4c() -> Dictionary:
	var W := 540; var H := 210
	var zones := {107: Rect2i(18, 5, 222, 200), 142: Rect2i(240, 66, 130, 76), 108: Rect2i(370, 35, 152, 140)}
	var o := _out_base(W, H, zones, .36, {142: .20, 108: .26})
	var y0 := randf_range(80, 130)
	_gate(o.g, Vector2(222, 104), Vector2(260, 104), 8.0); _gate(o.g, Vector2(352, 104), Vector2(390, 104), 8.0)
	var path := _road(o.g, [Vector2(24, y0), Vector2(125, randf_range(60, 150)), Vector2(240, 104), Vector2(305, 104), Vector2(370, 104), Vector2(462, 108)], 4.6)
	_out_rooms(o, zones, {107: 46, 142: 12, 108: 24})
	var edge := func(x: int) -> Vector2i:                   # 둑의 위·아래 용암 가 (들어가는 곳과 봉화가 선 곳만 불룩)
		var w := sin(x * .17) * 2.0 + sin(x * .05 + 1.0) * 3.0; var fade := maxi(0, maxi(244 - x, x - 366)) * 5
		return Vector2i(int(87 - w - 20 * exp(-pow((x - 282) / 13.0, 2))) - fade, int(121 + w + 20 * exp(-pow((x - 330) / 13.0, 2))) + fade)
	for x in range(242, 368):
		var e: Vector2i = edge.call(x)
		for y in range(e.x + 3, e.y - 2): o.g.s(x, y, 1)
	var dist := _out_finish(o, 28, int(y0))
	var m := _out_dict(o, dist, Vector2(28.5, floorf(y0) + .5)); var M := PM.M.new("px_ash"); M.g = o.g
	var sea := []                                           # 둑 위아래 용암: [x, 시작 y, 끝 y]
	for x in range(236, 376):
		var e: Vector2i = edge.call(x); sea.append([x, 0, maxi(0, e.x)]); sea.append([x, mini(H, e.y), H])
		for y in H: if y < e.x or y >= e.y: var k := Vector2i(x, y); o.g.s(x, y, 0); M.pxb[k] = true; M.clr[k] = true
	m.sea = sea; m.hot = true
	M.used.append([24.0, y0, 6.0]); var ds := []
	var hh := PM.door(M, "d_hearth", 478.5, 88.5); o.g.disc(478, 98, 9.5); ds.append([hh, 160]); _trail(o.g, M, path, hh + Vector2(0, 6))
	for q in [[107, 100, 20, "d_lava", 157], [107, 170, 190, "d_barrack", 159], [142, 282.5, 78.5, "d_watch4", 163]]:
		var c: Vector2 = _site(o, M, q[0], Vector2(q[1], q[2]), 7.2, path) if q[0] == 107 else Vector2(q[1], q[2]); var d := PM.door(M, q[3], c.x, c.y); ds.append([d, q[4]]); _trail(o.g, M, path, d + Vector2(0, 3))
	M.scene("bea_site", 330.5, 128.5); _trail(o.g, M, path, Vector2(330.5, 125.0), false)
	m.spots = {"beacon": Vector2(330.5, 128.0)}
	_wp(o, M, m, 107, path, Vector2(75, y0)); _wp(o, M, m, 108, path, Vector2(400, 104))
	PM.land(o, M, path, m.start, m, "ash3")
	_link(m, 24, y0, 140, 2); for q in ds: _link(m, q[0].x, q[0].y, q[1])
	return m

## 화로의 심장(162): 긴 불씨 길을 지나 장군의 자리로 (틀은 믿음의 계단 맨 밑과 같음)
static func gen_hearthhall(zid := 162) -> Dictionary:
	var g := Grid.new(80, 48); var rooms := [{"x": 5, "y": 19, "w": 9, "h": 9, "cx": 9, "cy": 23}, {"x": 17, "y": 13, "w": 28, "h": 21, "cx": 31, "cy": 23}, {"x": 50, "y": 11, "w": 25, "h": 25, "cx": 62, "cy": 22}]
	for r in rooms: for y in range(r.y, r.y + r.h): for x in range(r.x, r.x + r.w): g.s(x, y, 1)
	for q in [[13, 18, 21, 26], [43, 51, 20, 27]]: for x in range(q[0], q[1]): for y in range(q[2], q[3]): g.s(x, y, 1)
	for x in range(20, 44, 6): for y in [16, 30]: g.s(x, y, 0)
	for x in [53, 72]: g.s(x, 15, 0); g.s(x, 31, 0)
	var res := _finish(g, rooms, rooms[0]); res.zone_id = zid; res.far = rooms[2]; PM.hall(g, res, zid, false); return res

# ================================================================ 액트 5 (눈 덮인 산)

## 등불 고개(164) · 눈보라 비탈(165) · 하얀 숲(166)
static func gen_act5a() -> Dictionary:
	var W := 580; var H := 230
	var zones := {164: Rect2i(18, 50, 100, 100), 165: Rect2i(118, 10, 222, 205), 166: Rect2i(340, 10, 222, 205)}
	var o := _out_base(W, H, zones, .40, {164: .99, 165: .36, 166: .38})
	var F := Vector2(74, 112); var M := PM.M.new("px_snow"); M.g = o.g
	var yA := randf_range(55, 165); var yB := randf_range(50, 150); var ye := randf_range(60, 160)
	_gate(o.g, Vector2(100, 112), Vector2(140, 112), 6.0); _gate(o.g, Vector2(322, yA), Vector2(360, yA + randf_range(-8, 8)), 7.5)
	var path := _road(o.g, [Vector2(102, 112.5), Vector2(225, yB), Vector2(340, yA), Vector2(445, randf_range(50, 165)), Vector2(556, ye)], 4.2)
	_out_rooms(o, zones, {165: 42, 166: 40})
	var t := PXN.pass_town(M, o, F, 164)
	var dist := _out_finish(o, int(t.start.x), int(t.start.y))
	var m := _out_dict(o, dist, t.start); m.fire = t.fire; m.portal = t.portal; m.npc_pos = t
	M.used.append([556.0, ye, 6.0]); var ds := []
	for q in [[165, 215, 20, 6.6, "d_burrow", 173], [165, 280, 200, 7.2, "d_hunter", 178], [166, 470, 20, 8.0, "d_shrine5", 175]]:
		var c := _site(o, M, q[0], Vector2(q[1], q[2]), q[3], path); var d := PM.door(M, q[4], c.x, c.y); ds.append([d, q[5]]); _trail(o.g, M, path, d + Vector2(0, 3))
	_wp(o, M, m, 165, path, Vector2(185, yB)); _wp(o, M, m, 166, path, Vector2(380, yA)); m.wps[164] = t.town_wp
	PM.land(o, M, path, t.start, m, "snow1")
	for q in ds: _link(m, q[0].x, q[0].y, q[1])
	_link(m, 556, ye, 167, 2); return m

## 얼어붙은 호수(167) · 매달린 마을(168) · 푸른 빙하(169, 양옆이 찬물인 좁은 빙하)
static func gen_act5b() -> Dictionary:
	var W := 640; var H := 220
	var zones := {167: Rect2i(18, 5, 232, 210), 168: Rect2i(250, 5, 222, 210), 169: Rect2i(472, 66, 150, 84)}
	var o := _out_base(W, H, zones, .36, {167: .30, 168: .30, 169: .20})
	var y0 := randf_range(80, 140); var ya := randf_range(55, 165)
	_gate(o.g, Vector2(232, ya), Vector2(270, ya + randf_range(-8, 8)), 8.0); _gate(o.g, Vector2(454, 108), Vector2(492, 108), 8.0)
	var path := _road(o.g, [Vector2(24, y0), Vector2(130, randf_range(50, 170)), Vector2(250, ya), Vector2(360, randf_range(50, 170)), Vector2(472, 108), Vector2(545, 108), Vector2(616, 108)], 4.4)
	_out_rooms(o, zones, {167: 44, 168: 46, 169: 12})
	var edge := func(x: int) -> Vector2i:
		var w := sin(x * .16) * 2.2 + sin(x * .05 + 2.0) * 3.0; var fade := maxi(0, 478 - x) * 5
		return Vector2i(int(90 - w - 20 * exp(-pow((x - 540) / 13.0, 2))) - fade, int(126 + w) + fade)
	for x in range(476, 620):
		var e: Vector2i = edge.call(x)
		for y in range(e.x + 3, e.y - 2): o.g.s(x, y, 1)
	var dist := _out_finish(o, 28, int(y0))
	var m := _out_dict(o, dist, Vector2(28.5, floorf(y0) + .5)); var M := PM.M.new("px_snow"); M.g = o.g
	var sea := []
	for x in range(468, W):
		var e: Vector2i = edge.call(x) if x < 619 else Vector2i(90, 126); sea.append([x, 0, maxi(0, e.x)]); sea.append([x, mini(H, e.y), H])
		for y in H: if y < e.x or y >= e.y: var k := Vector2i(x, y); o.g.s(x, y, 0); M.pxb[k] = true; M.clr[k] = true
	m.sea = sea
	M.used.append([24.0, y0, 6.0]); M.used.append([616.0, 108.0, 6.0]); var ds := []
	for q in [[167, 130, 20, 7.0, "d_lake", 179], [168, 330, 20, 7.2, "d_mine5", 181], [168, 420, 200, 7.0, "d_store5", 183], [169, 540.5, 82.5, 0, "d_crevasse", 184]]:
		var c: Vector2 = _site(o, M, q[0], Vector2(q[1], q[2]), q[3], path) if q[0] != 169 else Vector2(q[1], q[2]); var d := PM.door(M, q[4], c.x, c.y); ds.append([d, q[5]]); _trail(o.g, M, path, d + Vector2(0, 3))
	_wp(o, M, m, 167, path, Vector2(70, y0)); _wp(o, M, m, 168, path, Vector2(290, ya)); _wp(o, M, m, 169, path, Vector2(505, 108))
	PM.land(o, M, path, m.start, m, "snow2")
	_link(m, 24, y0, 164, 2); for q in ds: _link(m, q[0].x, q[0].y, q[1])
	_link(m, 616, 108, 170, 2); return m

## 바람받이 능선(170) · 거인이 잠든 터(171) · 마지막 산마루(172)
static func gen_act5c() -> Dictionary:
	var W := 600; var H := 220
	var zones := {170: Rect2i(18, 5, 222, 210), 171: Rect2i(240, 5, 200, 210), 172: Rect2i(440, 40, 142, 140)}
	var o := _out_base(W, H, zones, .38, {170: .40, 171: .34, 172: .26})
	var y0 := randf_range(80, 140); var ya := randf_range(55, 165)
	_gate(o.g, Vector2(222, ya), Vector2(260, ya + randf_range(-8, 8)), 7.0); _gate(o.g, Vector2(422, 110), Vector2(460, 110), 8.0)
	var path := _road(o.g, [Vector2(24, y0), Vector2(125, randf_range(50, 170)), Vector2(240, ya), Vector2(340, randf_range(60, 160)), Vector2(440, 110), Vector2(522, 112)], 4.5)
	_out_rooms(o, zones, {170: 42, 171: 40, 172: 22})
	var dist := _out_finish(o, 28, int(y0))
	var m := _out_dict(o, dist, Vector2(28.5, floorf(y0) + .5)); var M := PM.M.new("px_snow"); M.g = o.g
	M.used.append([24.0, y0, 6.0]); var ds := []
	var hh := PM.door(M, "d_sky", 538.5, 92.5); o.g.disc(538, 102, 9.5); ds.append([hh, 190]); _trail(o.g, M, path, hh + Vector2(0, 6))
	for q in [[170, 110, 200, 7.0, "d_post5", 189], [171, 340, 20, 9.4, "d_tomb5", 186]]:
		var c := _site(o, M, q[0], Vector2(q[1], q[2]), q[3], path); var d := PM.door(M, q[4], c.x, c.y); ds.append([d, q[5]]); _trail(o.g, M, path, d + Vector2(0, 3))
	_wp(o, M, m, 170, path, Vector2(70, y0)); _wp(o, M, m, 171, path, Vector2(280, ya)); _wp(o, M, m, 172, path, Vector2(470, 110))
	PM.land(o, M, path, m.start, m, "snow3")
	_link(m, 24, y0, 167, 2); for q in ds: _link(m, q[0].x, q[0].y, q[1])
	return m
