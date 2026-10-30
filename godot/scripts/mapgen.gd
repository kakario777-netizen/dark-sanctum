class_name MapGen
## Large D2-style areas: winding outdoor fields (cellular + trails + clearings) and room/corridor crypts.
## Tile codes: 0 wall, 1 floor, 2 exit/stairs, 3 entrance, 4 side-cave mouth.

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
	return gen_field(big) if th == "field" else gen_dungeon(big)

static func _finish(ta: Array, W: int, H: int, rooms: Array, s: Dictionary) -> Dictionary:
	var t := PackedByteArray(ta)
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
	return {"W":W,"H":H,"t":t,"rooms":rooms,"start":st,"entr":Vector2(s.cx+.5, s.cy+.5),"stairs":Vector2(far.cx+.5, far.cy+.5),"far":far,"wpPos":wp,"dist":d}

static func gen_field(big: bool) -> Dictionary:
	var W := 150 if big else 96; var H := 112 if big else 76
	var t := []; t.resize(W*H); t.fill(0)
	for y in range(2, H-2):
		for x in range(2, W-2):
			t[y*W+x] = 0 if randf() < .4 else 1
	for _it in 5:
		var n := t.duplicate()
		for y in range(2, H-2):
			for x in range(2, W-2):
				var w := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if t[(y+dy)*W + x+dx] == 0: w += 1
				n[y*W+x] = 0 if w >= 5 else 1
		t = n
	var carve := func(x: int, y: int, r: int) -> void:
		for dy in range(-r, r+1):
			for dx in range(-r, r+1):
				var xx := x+dx; var yy := y+dy
				if xx > 1 and yy > 1 and xx < W-2 and yy < H-2 and dx*dx+dy*dy <= r*r+1: t[yy*W+xx] = 1
	for _k in (4 if big else 3):
		var x := 4.0; var y := float(D.RI(8, H-9)); var a := D.R(-.4, .4)
		while x < W-5:
			carve.call(roundi(x), roundi(y), 2); a = clampf(a + D.R(-.35, .35), -1, 1); x += cos(a); y = clampf(y + sin(a)*1.2, 5, H-6)
	for _k in (3 if big else 2):
		var y := 4.0; var x := float(D.RI(10, W-11)); var a := D.R(-.4, .4)
		while y < H-5:
			carve.call(roundi(x), roundi(y), 2); a = clampf(a + D.R(-.35, .35), -1, 1); y += cos(a); x = clampf(x + sin(a)*1.2, 5, W-6)
	var rooms: Array = []
	var k := 0
	while k < 4000 and rooms.size() < (64 if big else 34):
		k += 1
		var cx := D.RI(6, W-7); var cy := D.RI(6, H-7)
		if t[cy*W+cx] == 0: continue
		var ok := true
		for r in rooms:
			if absi(r.cx-cx) < 10 and absi(r.cy-cy) < 10: ok = false; break
		if not ok: continue
		carve.call(cx, cy, 3)
		rooms.append({"x":cx-4,"y":cy-4,"w":9,"h":9,"cx":cx,"cy":cy})
	var s: Dictionary = rooms[0]
	for r in rooms:
		if r.cx < s.cx: s = r
	return _finish(t, W, H, rooms, s)

static func gen_dungeon(big: bool) -> Dictionary:
	var W := 104 if big else 72; var H := W
	var t := []; t.resize(W*H); t.fill(0)
	var rooms: Array = []; var N := 34 if big else 18
	var k := 0
	while rooms.size() < N and k < 3000:
		k += 1
		var w := D.RI(6, 14 if big else 11); var h := D.RI(6, 12 if big else 10)
		var x := D.RI(2, W-w-3); var y := D.RI(2, H-h-3)
		var ok := true
		for r in rooms:
			if x < r.x+r.w+3 and x+w+3 > r.x and y < r.y+r.h+3 and y+h+3 > r.y: ok = false; break
		if ok: rooms.append({"x":x,"y":y,"w":w,"h":h,"cx":x+(w>>1),"cy":y+(h>>1)})
	var setf := func(x: int, y: int) -> void:
		if x > 0 and y > 0 and x < W-1 and y < H-1: t[y*W+x] = 1
	for r in rooms:
		for y in range(r.y, r.y+r.h):
			for x in range(r.x, r.x+r.w): setf.call(x, y)
		if r.w > 9 and r.h > 8 and randf() < .5:
			for p in [[r.x+2,r.y+2],[r.x+r.w-3,r.y+2],[r.x+2,r.y+r.h-3],[r.x+r.w-3,r.y+r.h-3]]: t[p[1]*W+p[0]] = 0
	var corr := func(a: Dictionary, b: Dictionary) -> void:
		var x: int = a.cx; var y: int = a.cy
		var cw := 3 if randf() < .35 else 2
		var hz := randf() < .5
		for pass_i in 2:
			if (pass_i == 0) == hz:
				while x != b.cx:
					for i in cw: setf.call(x, y+i)
					x += signi(b.cx - x)
			else:
				while y != b.cy:
					for i in cw: setf.call(x+i, y)
					y += signi(b.cy - y)
	var inT: Array = [rooms[0]]; var out: Array = rooms.slice(1)
	while not out.is_empty():
		var bi := 0; var bj := 0; var bd := 1 << 30
		for i in inT.size():
			for j in out.size():
				var dd: int = absi(inT[i].cx-out[j].cx) + absi(inT[i].cy-out[j].cy)
				if dd < bd: bd = dd; bi = i; bj = j
		corr.call(inT[bi], out[bj]); inT.append(out.pop_at(bj))
	for _i in (6 if big else 3):
		var a: Dictionary = D.pick(rooms); var b: Dictionary = D.pick(rooms)
		if a != b and absi(a.cx-b.cx) + absi(a.cy-b.cy) < 40: corr.call(a, b)
	var s: Dictionary = rooms[0]
	for r in rooms:
		if r.cx + r.cy < s.cx + s.cy: s = r
	return _finish(t, W, H, rooms, s)

static func gen_town() -> Dictionary:
	var W := 28; var H := 20
	var t := PackedByteArray(); t.resize(W*H)
	for y in range(1, H-1):
		for x in range(1, W-1): t[y*W+x] = 1
	for p in [[5,4],[5,5],[22,4],[22,5],[5,15],[22,15],[9,15],[18,15]]: t[p[1]*W+p[0]] = 0
	t[10*W+27] = 2
	return {"W":W,"H":H,"t":t,"start":Vector2(14,13.5),"stairs":Vector2(27.5,10.5),"rooms":[]}
