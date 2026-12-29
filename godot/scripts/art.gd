extends Node
## 그림 자리(슬롯) — res://art/<id>.png(.webp/.jpg) 가 있으면 그 그림, 없으면 가벼운 임시 그림.
## 슬롯 목록은 res://art/slots.json (크기·프레임 수·설명). 나중에 GPT 그림을 같은 이름으로 넣으면 그대로 바뀐다.
var slots := {}
var _cache := {}
var font: Font

func _ready() -> void:
	font = load("res://fonts/Hahmlet-SemiBold.ttf")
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
## 가운데 c에 상자 크기 b 안에 맞춰 아이콘 그리기
func icon(ci: CanvasItem, id: String, c: Vector2, b: float, mod := Color.WHITE) -> void:
	var t := tex(id)
	if t == null: return
	var s := t.get_size() * (b / maxf(t.get_width(), t.get_height()))
	ci.draw_texture_rect(t, Rect2(c - s / 2, s), false, mod)
## 기술 그림: 새 도트 아이콘, 없으면 예전 그림
func skill(ci: CanvasItem, i: int, r: Rect2, mod := Color.WHITE) -> void:
	var k: String = "sk_" + D.SK[i].img
	if has(k): ci.draw_texture_rect(tex(k), r, false, mod)
	else: ci.draw_texture_rect(AS.ui(k + ".jpg"), r, false, mod * D.SK[i].tint)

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

## 도트 1칸의 크기(화면 좌표). n = 1080p 폰에서 도트 하나가 몇 픽셀인지 → 항상 정수 픽셀이라 뭉개지지 않음
func ps(n := 2) -> float:
	var wh := float(get_window().size.y)
	return maxf(1.0, roundf(n * wh / 1080.0)) * get_viewport().get_visible_rect().size.y / wh

var _sbx := {}
func _box9(id: String, t: Texture2D, sl: Array) -> StyleBoxTexture:
	if not _sbx.has(id):
		var sb := StyleBoxTexture.new(); sb.texture = t
		for i in 4: sb.set_texture_margin([SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM][i], sl[i])
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT; sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		_sbx[id] = sb
	return _sbx[id]

## 그림이 있으면 r에 그리고 true. 없으면 종류별 임시 그림을 그리고 false
func draw(ci: CanvasItem, id: String, r: Rect2, mod := Color.WHITE, i := 0) -> bool:
	var t := frame(id, i); var S: Dictionary = slots.get(id, {})
	if t and S.has("slice") and S.slice is Array:     # 픽셀 9조각: 모서리는 그대로, 변·가운데는 늘리지 않고 이어 붙임
		var sl: Array = S.slice; var f := ps(int(S.get("px", 2)))
		f = minf(f, minf(r.size.x / float(sl[0] + sl[2] + 2), r.size.y / float(sl[1] + sl[3] + 1)))
		var sb := _box9(id, t, sl); sb.modulate_color = mod
		ci.draw_set_transform(r.position, 0, Vector2(f, f)); ci.draw_style_box(sb, Rect2(Vector2.ZERO, r.size / f)); ci.draw_set_transform(Vector2.ZERO)
		return true
	if t and str(S.get("kind", "")) == "tile":        # 바탕 무늬: 같은 크기로 이어 붙임
		var f := ps(int(S.get("px", 2))); var ts := t.get_size() * f
		var y := 0.0
		while y < r.size.y:
			var x := 0.0; var hh := minf(ts.y, r.size.y - y)
			while x < r.size.x:
				var ww := minf(ts.x, r.size.x - x)
				ci.draw_texture_rect_region(t, Rect2(r.position + Vector2(x, y), Vector2(ww, hh)), Rect2(0, 0, ww / f, hh / f), mod); x += ts.x
			y += ts.y
		return true
	if t:                                             # 비율 유지: 배경은 꽉 채우고 넘치는 쪽을 잘라냄, 나머지는 안에 맞춤
		var ts := t.get_size(); var k := ts.x / ts.y; var rk := r.size.x / maxf(1.0, r.size.y)
		if str(slots.get(id, {}).get("kind", "")) == "bg":
			var src := Rect2(Vector2.ZERO, ts)
			if rk > k: src.size.y = ts.x / rk; src.position.y = (ts.y - src.size.y) * .5
			else: src.size.x = ts.y * rk; src.position.x = (ts.x - src.size.x) * .5
			ci.draw_texture_rect_region(t, r, src, mod)
		else:
			var d := r
			if absf(rk - k) > .01:
				if rk > k: d.size.x = r.size.y * k
				else: d.size.y = r.size.x / k
				d.position += (r.size - d.size) * .5
			ci.draw_texture_rect(t, d, false, mod)
		return true
	placeholder(ci, id, r, mod)
	return false

## 바닥 기준(발끝) 가운데에 높이 h로 그림 — 캐릭터·물건용. 그림이 없으면 false
## 그림 둘레에 번지는 하얀 빛 테두리 (그림보다 사방 4칸 큼). 한 번 만들어 두고 다시 씀
func glow(id: String) -> Texture2D:
	var key := id + "#glow"
	if _cache.has(key): return _cache[key]
	var t := frame(id, 0)
	if t == null: return null
	var im := t.get_image()
	if im.is_compressed(): im.decompress()
	var w := im.get_width(); var h := im.get_height(); var o := Image.create(w + 8, h + 8, false, Image.FORMAT_RGBA8)
	var solid := PackedByteArray(); solid.resize((w + 8) * (h + 8))
	for y in h:
		for x in w: if im.get_pixel(x, y).a > .5: solid[(y + 4) * (w + 8) + x + 4] = 1
	var AL := [0.0, .95, .42, .2, .08]
	for y in h + 8:
		for x in w + 8:
			if solid[y * (w + 8) + x]: continue
			var best := 5
			for dy in range(-4, 5):
				for dx in range(-4, 5):
					var d: int = ceili(sqrt(dx * dx + dy * dy) - .3)
					if d >= best or x + dx < 0 or y + dy < 0 or x + dx >= w + 8 or y + dy >= h + 8: continue
					if solid[(y + dy) * (w + 8) + x + dx]: best = d
			if best < 5: o.set_pixel(x, y, Color(1, 1, 1, AL[best]))
	_cache[key] = ImageTexture.create_from_image(o); return _cache[key]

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
## 픽셀 그림(픽셀랩): 시트 한 장 = 가로 프레임 × 세로 8방향(남·남동·동·북동·북·북서·서·남서), 칸 64px
func dir8(fx: float, fy: float) -> int:
	var sx := fx - fy; var sy := (fx + fy) * .5
	if absf(sx) < .001 and absf(sy) < .001: return 0
	var a := atan2(sy, sx)                       # 화면 각도: 0=동, +90°=남
	# 비스듬한 그림은 화면에서 45°가 아니라 30°쯤으로 그려져 있음(바닥이 2:1로 눌림) → 15°·60°에서 나눔
	var d := rad_to_deg(absf(a)); var r := 0 if d < 15 else (1 if d < 60 else (2 if d <= 120 else (3 if d <= 165 else 4)))      # 동에서 서로 0~4
	return [2, 1, 0, 7, 6][r] if a >= 0 else [2, 3, 4, 5, 6][r]

func px_frame(id: String, dir: int, i: int) -> Texture2D:
	var t := tex(id)
	if t == null: return null
	var n := frames(id); var c := int(slots.get(id, {}).get("cell", 64))
	var key := "%s@%d:%d" % [id, dir, i % n]
	if _cache.has(key): return _cache[key]
	var at := AtlasTexture.new(); at.atlas = t; at.region = Rect2((i % n) * c, dir * c, c, c)
	_cache[key] = at
	return at

## 칸 64px → 게임 h px(정수배 아님이어도 도트는 NEAREST 필터로 선명), 발바닥 줄(foot)을 바닥점에 맞춤
## 주인공 그림은 방향마다 발 높이가 달라(뒷모습은 4칸 위) 그림자에서 떠 보임 → 같은 바닥에 서도록 내림 (남·남동·동·북동·북·북서·서·남서)
const FOOT_UP := [2, 0, 0, 3, 4, 3, 0, 0]
func draw_px(ci: CanvasItem, id: String, dir: int, i: int, h: float, mod := Color.WHITE, lift := 0.0) -> bool:
	var t := px_frame(id, dir, i)
	if t == null: return false
	var c := float(slots.get(id, {}).get("cell", 64)); var k := h / float(slots.get(id, {}).get("base", 64))
	var foot := float(slots.get(id, {}).get("foot", c - 4))
	if id.begins_with("px_bar_"): foot -= FOOT_UP[dir]
	ci.draw_texture_rect(t, Rect2(-c * k / 2, -foot * k - lift, c * k, c * k), false, mod)
	return true

## 서 있을 때 숨쉬기: 허리 위쪽만 도트 한 칸 내렸다 올림 (따로 그림 없이도 살아 있어 보임)
func draw_px_idle(ci: CanvasItem, id: String, dir: int, h: float, mod := Color.WHITE, ph := 0.0, waist := .68) -> bool:
	var t := tex(id)
	if t == null: return false
	var sl: Dictionary = slots.get(id, {}); var c := float(sl.get("cell", 64)); var k := h / float(sl.get("base", 64)); var foot := float(sl.get("foot", c - 4))
	var w := roundf(foot * waist); var dn := 1.0 if sin(G.time * 2.6 + ph) > .15 else 0.0
	var o := Vector2(-c * k / 2, -foot * k)
	ci.draw_texture_rect_region(t, Rect2(o + Vector2(0, w * k), Vector2(c, c - w) * k), Rect2(0, dir * c + w, c, c - w), mod)
	ci.draw_texture_rect_region(t, Rect2(o + Vector2(0, dn * k), Vector2(c, w) * k), Rect2(0, dir * c, c, w), mod)
	return true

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

## 아이템 아이콘 그림 자리: item_<계열>. 원칙 노말 코드 → 계열 (익셉·엘리트는 노말 코드로 찾음)
const ITEM_FAM := {"dgr": "dagger", "dir": "dagger", "bld": "dagger", "kri": "kris", "ssd": "sword", "bsd": "sword", "lsd": "sword", "wsd": "sword", "scm": "sword_curved", "sbr": "sword_curved", "flc": "sword_curved", "crs": "sword_crystal", "2hs": "sword_great", "clm": "sword_great", "gis": "sword_great", "bsw": "sword_great", "gsd": "sword_great", "flb": "sword_flame", "hax": "axe", "axe": "axe", "wax": "axe", "2ax": "axe_pick", "mpi": "axe_pick", "lax": "axe_broad", "bax": "axe_broad", "btx": "axe_great", "gax": "axe_great", "gix": "axe_great", "clb": "club", "spc": "club", "mac": "mace", "mst": "mace", "fla": "flail", "whm": "hammer", "mau": "hammer", "gma": "hammer", "scp": "scepter", "gsc": "scepter", "wsp": "scepter", "wnd": "wand", "ywn": "wand", "bwn": "wand_bone", "gwn": "wand_bone", "sst": "staff", "lst": "staff", "bst": "staff", "wst": "staff", "cst": "staff_gnarl", "spr": "spear", "spt": "spear", "pik": "spear", "tri": "trident", "brn": "trident", "bar": "polearm", "vou": "polearm", "pax": "polearm", "hal": "polearm", "scy": "scythe", "wsc": "scythe", "tkf": "throw_knife", "bkf": "throw_knife", "tax": "throw_axe", "bal": "throw_axe", "jav": "javelin", "pil": "javelin", "ssp": "javelin", "glv": "javelin", "tsp": "javelin", "sbw": "bow_short", "hbw": "bow_short", "sbb": "bow_short", "swb": "bow_short", "lbw": "bow_long", "cbw": "bow_long", "lbb": "bow_long", "lwb": "bow_long", "lxb": "xbow", "mxb": "xbow", "hxb": "xbow_heavy", "rxb": "xbow_heavy", "aqv": "arrows", "cqv": "bolts", "qui": "armor_cloth", "lea": "armor_leather", "hla": "armor_leather", "stu": "armor_leather", "rng": "armor_chain", "chn": "armor_chain", "scl": "armor_scale", "spl": "armor_scale", "brs": "armor_breast", "ltp": "armor_breast", "plt": "armor_plate", "fld": "armor_plate", "gth": "armor_gothic", "ful": "armor_gothic", "aar": "armor_gothic", "cap": "helm_cap", "skp": "helm_cap", "hlm": "helm", "fhl": "helm", "ghm": "helm_great", "crn": "crown", "msk": "helm_mask", "bhm": "helm_mask", "ba2": "barb_horned", "ba3": "barb_horned", "ba4": "barb_horned", "ba1": "barb_beast", "ba5": "barb_beast", "buc": "shield_round", "sml": "shield_round", "lrg": "shield_kite", "kit": "shield_kite", "tow": "shield_tower", "gts": "shield_tower", "spk": "shield_spike", "bsh": "shield_spike", "lgl": "gloves", "vgl": "gloves", "mgl": "gloves", "tgl": "gauntlets", "hgl": "gauntlets", "lbt": "boots", "vbt": "boots", "mbt": "boots", "tbt": "boots_iron", "hbt": "boots_iron", "lbl": "belt", "vbl": "belt", "mbl": "belt_iron", "tbl": "belt_iron", "hbl": "belt_iron", "hp1": "pot_hp_s", "hp2": "pot_hp_s", "hp3": "pot_hp_m", "hp4": "pot_hp_l", "hp5": "pot_hp_l", "mp1": "pot_mp_s", "mp2": "pot_mp_s", "mp3": "pot_mp_m", "mp4": "pot_mp_l", "mp5": "pot_mp_l", "rvs": "pot_rejuv_s", "rvl": "pot_rejuv_l", "vps": "pot_stamina", "yps": "pot_antidote", "wms": "pot_thaw", "tsc": "scroll_tp", "tbk": "book_tp", "isc": "scroll_id", "ibk": "book_id", "key": "key", "gld": "gold", "gcv": "gem_amethyst", "gfv": "gem_amethyst", "gsv": "gem_amethyst", "gzv": "gem_amethyst", "gpv": "gem_amethyst", "gcy": "gem_topaz", "gfy": "gem_topaz", "gsy": "gem_topaz", "gly": "gem_topaz", "gpy": "gem_topaz", "gcb": "gem_sapphire", "gfb": "gem_sapphire", "gsb": "gem_sapphire", "glb": "gem_sapphire", "gpb": "gem_sapphire", "gcg": "gem_emerald", "gfg": "gem_emerald", "gsg": "gem_emerald", "glg": "gem_emerald", "gpg": "gem_emerald", "gcr": "gem_ruby", "gfr": "gem_ruby", "gsr": "gem_ruby", "glr": "gem_ruby", "gpr": "gem_ruby", "gcw": "gem_diamond", "gfw": "gem_diamond", "gsw": "gem_diamond", "glw": "gem_diamond", "gpw": "gem_diamond", "skc": "gem_skull", "skf": "gem_skull", "sku": "gem_skull", "skl": "gem_skull", "skz": "gem_skull", "jew": "jewel", "rin": "ring", "amu": "amulet", "cm1": "charm_small", "cm2": "charm_large", "cm3": "charm_grand", "bks": "quest_scroll", "bkd": "quest_scroll", "leg": "quest_leg", "hdm": "quest_malus", "box": "cube", "r01": "rune", "r02": "rune", "r03": "rune", "r04": "rune", "r05": "rune", "r06": "rune", "r07": "rune", "r08": "rune", "r09": "rune", "r10": "rune", "r11": "rune", "r12": "rune", "r13": "rune", "r14": "rune", "r15": "rune", "r16": "rune", "r17": "rune", "r18": "rune", "r19": "rune", "r20": "rune", "r21": "rune", "r22": "rune", "r23": "rune", "r24": "rune", "r25": "rune", "r26": "rune", "r27": "rune", "r28": "rune", "r29": "rune", "r30": "rune", "r31": "rune", "r32": "rune", "r33": "rune"}

func item_fam(it: Dictionary) -> String:
	if not it.has("d2"): return ""
	var code: String = it.d2.code
	if ITEM_FAM.has(code): return ITEM_FAM[code]
	var b := DB.base(code)
	var nc: String = b.get("normcode", code) if not b.is_empty() else code
	return ITEM_FAM.get(nc, "")


## 던전 묶음(타일셋) — 지역 번호(lid)로: 1막 묘지·감옥·성당, 2막 하수도·왕궁 지하·무덤, 동굴
func tset_of(A: Dictionary) -> String:
	if str(A.get("th", "")) == "cave": return "cave"
	var lid := int(A.get("lid", 0))
	if lid >= 28 and lid <= 31: return "jail"
	if lid >= 32 and lid <= 37: return "cathedral"
	if lid >= 47 and lid <= 49: return "sewer"
	if lid >= 50 and lid <= 54: return "palace"
	if lid >= 55 and lid <= 73: return "tomb"
	return "crypt"
