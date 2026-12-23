extends Node2D
## Static floor for a 16x16 tile block: textured iso floor tiles + soft wall occlusion + exit/entrance markings.
## Drawn once (CanvasItem caches the commands), so a huge map costs nothing per frame.

var A: Dictionary
var TSd: Dictionary
var c0 := Vector2i.ZERO
var size := Vector2i(16, 16)

const IW := 32.0
const IH := 16.0
const TS := 48.0
const FL := {"dungeon":[16,17,18,19,16,17,18,19,36,37,38,39,40,41,42,43,44,45,46,47],"grass":[16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31],"cobble":[32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47]}

const CAVE_FL := [16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,48,49,50,51,52,53,54,55]
func _floor(x: int, y: int, h: int) -> Array:
	var road: bool = A.map.has("road") and A.map.road[y*A.map.W + x] != 0
	var town: bool = A.map.has("zone") and A.map.zone[y*A.map.W + x] == 1
	if A.map.get("desert", false):        # 사막: 흙·모래 바닥, 마을과 길은 돌 포장
		if road or (A.map.has("zone") and A.map.zone[y*A.map.W + x] == 40): return [AS.A.tiles.grass, FL.cobble[h % 16]] if road else [AS.A.tiles.cave, CAVE_FL[h % 16]]
		return [AS.A.tiles.cave, CAVE_FL[h % CAVE_FL.size()]]
	if town: return [TSd, FL.cobble[h % 16] if road else FL.grass[h % 16]]
	if A.th == "field":
		if road: return [AS.A.tiles.cave, CAVE_FL[h % 16]]
		return [TSd, FL.grass[h % 16]]
	if A.th == "cave": return [TSd, CAVE_FL[h % CAVE_FL.size()]]
	return [TSd, FL.dungeon[8 + (h >> 3) % 12] if h % 7 == 0 else FL.dungeon[h % 8]]

## 생성 그림 바닥 (없으면 null → 예전 타일)
const GEN_REP := 3.0     # 그림 한 장이 덮는 타일 수
func _gen(x: int, y: int) -> Texture2D:
	var road: bool = A.map.has("road") and A.map.road[y*A.map.W + x] != 0
	var town: bool = A.map.has("zone") and A.map.zone[y*A.map.W + x] == 1
	# 2D 그림 자리 바닥(있으면 먼저): floor_town·floor_road·floor_field·floor_dirt·floor_cave·floor_crypt·floor_sand·floor_sandstone
	var fk := ""
	if A.map.get("desert", false): fk = "floor_sandstone" if road else "floor_sand"
	elif town: fk = "floor_road" if road else "floor_town"
	elif A.th == "field": fk = "floor_dirt" if road else "floor_field"
	elif A.th == "cave": fk = "floor_cave"
	else: fk = "floor_" + Art.tset_of(A) if Art.has("floor_" + Art.tset_of(A)) else "floor_crypt"
	var at := Art.tex(fk)
	if at: return at
	if A.map.get("desert", false): return AS.tex("img/gen/f_sandstone.webp") if road else null
	if town: return AS.tex("img/gen/f_cobble.webp" if road else "img/gen/f_grass1.webp")
	if A.th == "field": return null if road else AS.tex("img/gen/f_grass2.webp")
	if A.th == "cave": return null
	return AS.tex("img/gen/f_dungeon.webp")

func _ready() -> void: texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

var _meshes: Array = []      # 그리는 동안 살아 있어야 함
## 바닥 칸들을 그림별로 한 덩어리(메시)로 — 칸마다 그래픽 버퍼를 잡으면 폰 드라이버가 못 버팀
func _draw_floor_mesh(batch: Dictionary) -> void:
	_meshes.clear()
	for tx in batch:
		var b: Array = batch[tx]; var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = b[0]; arr[Mesh.ARRAY_TEX_UV] = b[1]; arr[Mesh.ARRAY_COLOR] = b[2]; arr[Mesh.ARRAY_INDEX] = b[3]
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_meshes.append(m); draw_mesh(m, tx)

func _draw() -> void:
	var batch := {}; var tiles := []; var stairs := []
	var mp: Dictionary = A.map; var W: int = mp.W; var H: int = mp.H; var t: PackedByteArray = mp.t
	var x1 := mini(W, c0.x + size.x); var y1 := mini(H, c0.y + size.y)
	var field: bool = A.th == "field" or A.th == "town"
	for y in range(c0.y, y1):
		for x in range(c0.x, x1):
			var tv: int = t[y*W+x]
			if tv == 0 and not field: continue     # outdoors the ground continues under the forest
			var h: int = (((x * 73856093) & 0xFFFFFFFF) ^ ((y * 19349663) & 0xFFFFFFFF))
			var c := Vector2((x-y)*IW, (x+y+1)*IH)
			var gt := _gen(x, y)
			if gt:
				var u := Vector2(x, y) / GEN_REP; var q := 1.0 / GEN_REP
				var cc := Color(.82, .82, .78) if tv == 0 else Color.WHITE
				if not batch.has(gt): batch[gt] = [PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
				var bt: Array = batch[gt]; var n0: int = bt[0].size()
				bt[0].append_array(PackedVector2Array([c + Vector2(0, -IH), c + Vector2(IW, 0), c + Vector2(0, IH), c + Vector2(-IW, 0)]))
				bt[1].append_array(PackedVector2Array([u, u + Vector2(q, 0), u + Vector2(q, q), u + Vector2(0, q)]))
				for i in 4: bt[2].append(cc)
				bt[3].append_array(PackedInt32Array([n0, n0 + 1, n0 + 2, n0, n0 + 2, n0 + 3]))
			else:
				var fl := _floor(x, y, h)
				tiles.append([fl[0], fl[1], c, Color(.82, .82, .78) if tv == 0 else Color.WHITE])
			if tv == 2 and not field: stairs.append(c)
	_draw_floor_mesh(batch)
	for q in tiles: AS.draw_tile(self, q[0], q[1], q[2], 1.0, q[3])
	for c in stairs:
				if not Art.draw_feet(self, "obj_stairs_down", c + Vector2(0, IH * 1.1), IH * 3.2): AS.draw_tile(self, AS.A.tiles.dungeon, 286, c, .5)
	# tile-space overlay (ambient occlusion along walls, stair markings)
	draw_set_transform_matrix(Transform2D(Vector2(IW/TS, IH/TS), Vector2(-IW/TS, IH/TS), Vector2.ZERO))
	var aok := .35 if field else 1.0
	var is_wall := func(x: int, y: int) -> bool: return x < 0 or y < 0 or x >= W or y >= H or t[y*W+x] == 0
	for y in range(c0.y, y1):
		for x in range(c0.x, x1):
			var tv: int = t[y*W+x]
			if tv == 0: continue
			var n: bool = is_wall.call(x, y-1); var w: bool = is_wall.call(x-1, y); var nw: bool = is_wall.call(x-1, y-1)
			if n or w or nw:
				for i in 4:
					var col := Color(0, 0, 0, (.22 - i*.05) * aok); var d := 4.0 + i*6
					if n: draw_rect(Rect2(x*TS, y*TS, TS, d), col)
					if w: draw_rect(Rect2(x*TS, y*TS, d, TS), col)
					if nw and not n and not w: draw_rect(Rect2(x*TS, y*TS, d, d), col)
			if tv == 3:
				for i in 3: draw_rect(Rect2(x*TS+10, y*TS+6+i*12, 28, 7), Color(170/255.0, 150/255.0, 120/255.0, .25+i*.12))
	draw_set_transform_matrix(Transform2D.IDENTITY)
