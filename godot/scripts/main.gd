extends Node
## Root: owns the world SubViewport, the 2.5D re-projection, the HUD and the game loop.

const PK := 0.2   # perspective strength: far (top) rows shrink to (1-PK)

var svp: SubViewport
var world: Node2D
var screen: TextureRect
var hud: Control
var phys := Vector2(1280, 720)

const WARP := """
shader_type canvas_item;
uniform float pk = 0.2;
void fragment() {
	float e = 1.0 - UV.y;
	float v = e / (1.0 - pk * e);
	float k = 1.0 / (1.0 + pk * v);
	vec2 src = vec2((UV.x - 0.5) * (1.0 - pk) / k + 0.5, 1.0 - v * (1.0 - pk));
	COLOR = texture(TEXTURE, src);
}
"""

func _ready() -> void:
	svp = SubViewport.new()
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	svp.disable_3d = true
	add_child(svp)
	world = preload("res://scripts/world.gd").new()
	svp.add_child(world)
	screen = TextureRect.new()
	screen.texture = svp.get_texture()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = WARP; sm.shader = sh; sm.set_shader_parameter("pk", PK)
	screen.material = sm
	add_child(screen)
	var layer := CanvasLayer.new(); layer.layer = 1; add_child(layer)
	hud = preload("res://scripts/hud.gd").new()
	hud.main = self
	layer.add_child(hud)
	get_viewport().size_changed.connect(_resize)
	G.area_entered.connect(func(): world.build(G.area))
	_resize()

func _resize() -> void:
	phys = Vector2(get_window().size)
	svp.size = Vector2i(ceili(phys.x / (1.0 - PK)), ceili(phys.y / (1.0 - PK)))

## world-pixel scale (physical px per world px): ~20 iso rows tall, like the web build
func zoom() -> float:
	return clampf(minf(phys.y / (20.0 * 16.0), phys.x / 700.0), 1.0, 8.0)

func _process(dt: float) -> void:
	hud.poll_input()
	G.update(minf(dt, .05))
	if G.area.is_empty(): return
	var s := zoom()
	var RW := float(svp.size.x); var RH := float(svp.size.y)
	var cc := D.iso(G.cam.x, G.cam.y) + Vector2(0, -18)
	var sk := G.shake * (phys.y / 440.0)
	world.scale = Vector2(s, s)
	world.position = Vector2(RW/2 - cc.x*s + randf_range(-sk, sk), RH - (phys.y/2)/(1 - PK/2) - cc.y*s + randf_range(-sk, sk))

## world tile coords → HUD canvas coords (through the 2.5D warp)
func to_screen(x: float, y: float) -> Vector2:
	var p := world.position + D.iso(x, y) * world.scale.x
	var RW := float(svp.size.x); var RH := float(svp.size.y)
	var u := p.x - RW/2; var v := RH - p.y
	var k := 1.0 / (1.0 + PK / phys.y * v)
	var dp := Vector2(u*k + phys.x/2, phys.y - v*k)
	return dp * (hud.size.x / phys.x)

# ---------- headless screenshot harness: godot -- --shot=/path.png --floor=3 --frames=60 ----------
var _shot := {}
var _frames := 0
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_shot[kv[0]] = kv[1] if kv.size() > 1 else "1"

func _physics_process(_dt: float) -> void:
	_bot_step()
	if _shot.is_empty() or not _shot.has("shot"): return
	_frames += 1
	if _frames == 3:
		hud.mode = "play"; G.start(false)
		G.P.lvl = int(_shot.get("lvl", "14")); G.P.kp = G.P.lvl; G.P.sp = 0; G.auto_skills(); G.P.life = G.P.st.maxLife; G.P.mana = G.P.st.maxMana
		var f := int(_shot.get("floor", "0"))
		if f: G.travel(f, "entrance")
		if _shot.has("bigmap"): hud.big_map = true; G.area.exp.fill(1)
		if _shot.has("fight"):
			for i in 3:
				var m := G.spawn(G.area, ["zombie","skel","brute"][i], 5, i % 2, G.pl.x + 1.4 + i*.6, G.pl.y + 1.2 - i*.5, 999)
				m.aggro = false
			G.toast("테스트 전투")
	if _frames == 6 and _shot.has("act"): G.act(int(_shot.act))
	if _frames == int(_shot.get("frames", "40")):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot.shot)
		get_tree().quit()

# ---------- soak test bot: godot --headless -- --bot=4000 ----------
var _bot := 0
func _bot_step() -> void:
	if not _shot.has("bot"): return
	_bot += 1
	if _bot == 2:
		hud.mode = "play"; G.start(false); G.P.lvl = 12; G.P.kp = 12; G.auto_skills(); G.P.life = G.P.st.maxLife
		G.travel(1, "entrance")
	if _bot < 3: return
	if G.pl.dead: hud.dead_lost = -1; G.respawn(); G.travel(1, "entrance"); return
	G.P.life = maxf(G.P.life, G.P.st.maxLife * .5)
	var tgt = G.nearest_mon(400)
	if tgt != null and G._d(tgt, G.pl) > 2.5 and G.free_at(tgt.x + .8, tgt.y, G.pl.r):
		G.pl.x = tgt.x + .8; G.pl.y = tgt.y
	var goal := Vector2(G.area.map.stairs) if tgt == null else Vector2(tgt.x, tgt.y)
	var dv := goal - Vector2(G.pl.x, G.pl.y)
	var sv := D.iso(dv.x, dv.y).normalized()
	G.inp.jx = sv.x if dv.length() > 1.2 else 0.0; G.inp.jy = sv.y if dv.length() > 1.2 else 0.0
	if tgt != null and dv.length() < 3: G.act("atk")
	if _bot % 90 == 0: G.act(randi() % 4)
	if _bot % 40 == 0 and G.ctx_act != null and G.ctx_act.type in ["loot", "obj"]: G.interact()
	if _bot % 400 == 0: G.drink("h"); G.P.mana = G.P.st.maxMana
	if _bot % 1500 == 0 and G.area.kind != "town": G.travel(G.area.floor + 1, "entrance")
	if _bot % 500 == 0: print("bot ", _bot, " floor ", G.area.floor, " lvl ", G.P.lvl, " mons ", G.area.mons.size(), " loot ", G.area.loot.size(), " inv ", G.P.inv.size())
	if _bot >= int(_shot.bot): get_tree().quit()
