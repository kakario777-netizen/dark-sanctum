extends Node
## 그림 자리(슬롯) — res://art/<id>.png(.webp/.jpg) 가 있으면 그 그림, 없으면 가벼운 임시 그림.
## 슬롯 목록은 res://art/slots.json (크기·프레임 수·설명). 나중에 GPT 그림을 같은 이름으로 넣으면 그대로 바뀐다.
var slots := {}
var _cache := {}
var font: Font

func _ready() -> void:
	font = load("res://fonts/NanumMyeongjo-Bold.ttf")
	var f := FileAccess.open("res://art/slots.json", FileAccess.READ)
	if f:
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary: slots = j

func tex(id: String) -> Texture2D:
	if _cache.has(id): return _cache[id]
	var t: Texture2D = null
	for ext in [".png", ".webp", ".jpg"]:
		var p: String = "res://art/" + id + ext
		if ResourceLoader.exists(p): t = load(p); break
	_cache[id] = t
	return t

func has(id: String) -> bool: return tex(id) != null

func frames(id: String) -> int: return int(slots.get(id, {}).get("frames", 1))

## 가로로 이어진 프레임 묶음에서 i번째 칸
func frame(id: String, i: int) -> Texture2D:
	var t := tex(id)
	if t == null: return null
	var n := frames(id)
	if n <= 1: return t
	var key := "%s#%d" % [id, i % n]
	if _cache.has(key): return _cache[key]
	var a := AtlasTexture.new(); a.atlas = t
	var w := t.get_width() / float(n)
	a.region = Rect2(w * (i % n), 0, w, t.get_height())
	_cache[key] = a
	return a

## 그림이 있으면 r에 그리고 true. 없으면 종류별 임시 그림을 그리고 false
func draw(ci: CanvasItem, id: String, r: Rect2, mod := Color.WHITE, i := 0) -> bool:
	var t := frame(id, i)
	if t:
		ci.draw_texture_rect(t, r, false, mod)
		return true
	placeholder(ci, id, r, mod)
	return false

## 바닥 기준(발끝) 가운데에 높이 h로 그림 — 캐릭터·물건용. 그림이 없으면 false
func draw_feet(ci: CanvasItem, id: String, feet: Vector2, h: float, mod := Color.WHITE, i := 0) -> bool:
	var t := frame(id, i)
	if t == null: return false
	var s := t.get_size() * (h / t.get_size().y)
	ci.draw_texture_rect(t, Rect2(feet - Vector2(s.x / 2, s.y), s), false, mod)
	return true

func placeholder(ci: CanvasItem, id: String, r: Rect2, mod := Color.WHITE) -> void:
	var k: String = slots.get(id, {}).get("kind", "")
	match k:
		"bg":
			for i in 12:
				var f := float(i) / 12.0
				ci.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * f, r.size.x, r.size.y / 12.0 + 1), Color(.05 + .03 * f, .035 + .015 * f, .03, 1) * mod)
		"ui", "btn":
			ci.draw_rect(r, Color(.07, .05, .035, .92) * mod)
			ci.draw_rect(r.grow(-1), Color(.55, .42, .24, .9) * mod, false, 2.0)
			ci.draw_rect(r.grow(-5), Color(.3, .22, .12, .7) * mod, false, 1.0)
		"ring", "none":
			pass
		"fx":
			ci.draw_circle(r.get_center(), minf(r.size.x, r.size.y) * .35, Color(1, .6, .2, .25) * mod)
		_:
			ci.draw_rect(r, Color(.12, .1, .08, .5) * mod)
			ci.draw_rect(r, Color(.5, .4, .3, .6) * mod, false, 1.0)
			ci.draw_string(font, r.position + Vector2(4, 14), id, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, 11, Color(.8, .7, .5, .8) * mod)

# ===================== 유닛 (4방향 한 장: 0 남 · 1 서 · 2 북 · 3 동) =====================
func dir4(fx: float, fy: float) -> int:
	var sx := fx - fy; var sy := (fx + fy) * .5
	if absf(sx) > absf(sy) * 1.2: return 3 if sx > 0 else 1
	return 0 if sy >= 0 else 2

## st: walk(걷기 위상, 없으면 숨쉬기), lunge(0~1 덤비기), ldx/ldy(덤비는 화면 방향), mod, dead(0~1 쓰러짐), lift, ph
func draw_unit(ci: CanvasItem, id: String, dir: int, h: float, st := {}) -> bool:
	var t := frame(id, dir)
	if t == null: return false
	var s := t.get_size() * (h / t.get_size().y)
	var off := Vector2(0, -float(st.get("lift", 0.0)))
	var rot := 0.0; var sc := Vector2.ONE
	var dead: float = st.get("dead", 0.0)
	if dead > 0:
		rot = (PI * .5 if dir != 1 else -PI * .5) * dead; off.y += s.x * .15 * dead
	elif st.has("walk"):
		var w: float = st.walk
		off.y -= absf(sin(w)) * h * .05; rot = sin(w) * .05
	else:
		sc.y = 1.0 + sin(G.time * 2.2 + float(st.get("ph", 0.0))) * .015
	var lg: float = st.get("lunge", 0.0)
	if lg > 0: off += Vector2(st.get("ldx", 0.0), st.get("ldy", 0.0)) * lg * h * .2; rot += (.12 if dir != 1 else -.12) * lg
	ci.draw_set_transform(off, rot, sc)
	ci.draw_texture_rect(t, Rect2(-s.x / 2, -s.y, s.x, s.y), false, st.get("mod", Color.WHITE))
	ci.draw_set_transform(Vector2.ZERO)
	return true

## 화면 방향(바라보는 쪽) 단위 벡터
func scr_dir(fx: float, fy: float) -> Vector2:
	return Vector2(fx - fy, (fx + fy) * .5).normalized()
