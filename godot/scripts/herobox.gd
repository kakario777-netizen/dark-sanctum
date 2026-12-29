extends Control
## 능력치 창 위쪽: 지금 입은 갑옷 단계의 픽셀 주인공을 크게 (천천히 숨쉬기)
func _ready() -> void: texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	var cls: String = G.P.get("cls", "bar")
	var t: int = preload("res://scripts/heroview.gd").armor_tier(G.P.eq)
	var base: String = preload("res://scripts/heroview.gd").px_base(cls, t, G.P.eq)
	if not Art.has(base + "idle"): return
	var id := base + ("breathe" if Art.has(base + "breathe") else "idle")
	var fi := int(Time.get_ticks_msec() / 160.0) % maxi(1, Art.frames(id))
	var h := minf(size.y * 1.25, size.x * .6 / 30.0 * 64.0); var cx := size.x * .58          # 왼손 쪽 무기 끝까지 보이게
	draw_circle(Vector2(cx, size.y - 4), size.y * .32, Color(0, 0, 0, .35))
	draw_set_transform(Vector2(cx, size.y - 4))
	Art.draw_px(self, id, 0, fi, h, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
