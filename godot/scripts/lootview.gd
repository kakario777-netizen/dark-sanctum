extends Node2D
## Item / gold / potion lying on the ground (Flare loot atlas) with rarity glow.

var l: Dictionary
const LOOT_MAP := {"dagger":"dagger","sword":"shortsword","great":"greatsword","axe":"hand_axe","hammer":"war_hammer","armor":"leather_armor","helm":"clothes","shield":"shield",
	"gloves":"pouch","boots":"boots","belt":"belt","ring":"ring","amulet":"gem","rune":"scroll"}

func _ready() -> void:
	position.y -= 6   # sort just behind actors standing on the same spot

func _process(_dt: float) -> void:
	if l.kind == "item" and (l.it.r >= 2 or D.is_rune(l.it)): queue_redraw()

func _key() -> String:
	if l.kind == "gold": return "coins100" if l.amt > 60 else ("coins25" if l.amt > 15 else "coins5")
	if l.kind == "pot": return "mp_potion" if str(l.code).begins_with("mp") else "hp_potion"
	if l.kind == "scroll": return "scroll"
	if l.kind == "key": return "pouch"
	var b: Dictionary = D.BASES[l.it.b]
	if l.it.has("d2"):
		return {"dagger":"dagger","sword":"shortsword","axe":"hand_axe","hammer":"war_hammer","spear":"longsword","pole":"greatsword","staff":"greatsword",
			"armor":"leather_armor","helm":"clothes","shield":"shield","gloves":"pouch","boots":"boots","belt":"belt","ring":"ring","amulet":"gem",
			"rune":"scroll","gem":"gem","jewel":"gem","charm":"pouch"}.get(b.cat, "pouch")
	var k: String = LOOT_MAP.get(b.cat, "pouch")
	if b.cat == "armor": k = "clothes" if l.it.b == "quilt" else ("steel_armor" if (l.it.b == "chain" or l.it.b == "plate") else "leather_armor")
	if l.it.b == "broad": k = "longsword"
	if l.it.b == "buckler": k = "buckler"
	return k

func _draw() -> void:
	var L: Dictionary = AS.A.loot
	var f = L.l.get(_key())
	var o := Vector2(0, 6)
	if l.kind == "item" and (l.it.r >= 2 or D.is_rune(l.it)):
		var c: Color = G.loot_col(l); c.a = .2
		draw_set_transform(o, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 16 + sin(G.time*4)*3, c); draw_set_transform(Vector2.ZERO)
	if l.kind == "item":
		var af: String = Art.item_fam(l.it)
		if af != "" and Art.has("item_" + af):
			var t: Texture2D = Art.tex("item_" + af)
			texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; var k := 38.0 / maxf(t.get_width(), t.get_height())
			draw_set_transform(o + Vector2(0, -6), .5, Vector2(k, k * .8))
			draw_texture(t, -t.get_size() / 2)
			draw_set_transform(Vector2.ZERO); return
	var pk := {"pot": "item_" + str(Art.ITEM_FAM.get(str(l.get("code", "")), "pot_hp_s")), "gold": "item_gold", "scroll": "item_scroll_tp", "key": "item_key"}.get(l.kind, "") as String
	if pk != "" and Art.has(pk): texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; Art.icon(self, pk, o + Vector2(0, -8), 26.0 if l.kind != "gold" else 24.0); return
	if f == null:
		draw_circle(o, 4, G.loot_col(l)); return
	var s := 1.0 / AS.LOOT_S
	var tint := Color.WHITE
	if l.kind == "pot": tint = preload("res://scripts/hud.gd").pot_tint(str(l.code))
	draw_texture_rect_region(AS.tex(L.img), Rect2(o.x - f[4]*s, o.y - f[5]*s + 4, f[2]*s, f[3]*s), Rect2(f[0], f[1], f[2], f[3]), tint)
