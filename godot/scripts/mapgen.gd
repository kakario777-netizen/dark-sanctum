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
	t[far.cy*W + far.cx] = 2; t[s.cy*W + s.cx] = 3
	var free := func(x: int, y: int) -> bool: return x > 0 and y > 0 and x < W-1 and y < H-1 and t[y*W+x] == 1
	var near := func(x: int, y: int) -> Vector2:
		for r in range(1, 6):
			for dy in range(-r, r+1):
				for dx in range(-r, r+1):
					if free.call(x+dx, y+dy) and free.call(x+dx+1, y+dy) and free.call(x+dx, y+dy+1):
						return Vector2(x+dx+.5, y+dy+.5)
		return Vector2(x+.5, y+.5)
	var st: Vector2 = Vector2(s.cx+.5, s.cy+1.5) if free.call(s.cx, s.cy+1) else near.call(s.cx, s.cy+1)
	var wp: Vector2 = Vector2(s.cx+2.5, s.cy+.5) if free.call(s.cx+2, s.cy) else near.call(s.cx+2, s.cy-1)
	# deco cells must stay blocked; drop any that ended up unreachable-floor-adjacent junk
	return {"W":W,"H":H,"t":t,"road":G_.road,"deco":G_.deco,"rooms":rooms,"start":st,"entr":Vector2(s.cx+.5, s.cy+.5),
		"stairs":Vector2(far.cx+.5, far.cy+.5),"far":far,"wpPos":wp,"dist":d}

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

static func gen_dungeon(big: bool) -> Dictionary:
	var W := 104 if big else 72; var H := W
	var g := Grid.new(W, H)
	var rooms: Array = []; var N := 30 if big else 16
	var k := 0
	while rooms.size() < N and k < 4000:
		k += 1
		var shape := randi() % 6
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
	var s: Dictionary = rooms[0]
	for r in rooms:
		if r.cx + r.cy < s.cx + s.cy: s = r
	return _finish(g, rooms, s)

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
