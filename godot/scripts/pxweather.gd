extends Node2D
## 지역 분위기: 서리 평원은 푸르스름한 빛과 눈발, 묘역은 어두운 보랏빛과 낮은 안개. 화면 하나에 노드 하나로만 그림
var world
var base := Color.WHITE       # 원래 지역 빛
var k3 := 0.0                 # 서리 0~1
var k17 := 0.0                # 묘역 0~1
var P: Array = []
var t := 0.0
func _ready() -> void:
	z_index = 900; z_as_relative = false
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; material = m
	for i in 110: P.append(Vector3(randf(), randf(), randf_range(.4, 1.0)))
func _process(dt: float) -> void:
	var z: int = G.zone_now(); t += dt
	k3 = move_toward(k3, 1.0 if z == 3 else 0.0, dt * .7); k17 = move_toward(k17, 1.0 if z == 17 else 0.0, dt * .7)
	if world.modulate_node != null and not G.safe_gfx: world.modulate_node.color = base.lerp(Color(base.r * .98, base.g * 1.06, base.b * 1.2), k3).lerp(Color(base.r * .78, base.g * .78, base.b * 1.0), k17)
	visible = k3 > 0.01 or k17 > .01
	if visible: queue_redraw()
func _draw() -> void:
	var inv := get_global_transform_with_canvas().affine_inverse() * get_viewport().get_visible_rect(); var s := inv.size
	if k3 > .01:
		for i in P.size():                                    # 눈발: 세계에 붙어 움직여 걸을 때 자연스럽게 흐름
			var q: Vector3 = P[i]; var v := Vector2(-26 - 18 * q.z, 46 + 40 * q.z)
			var p := Vector2(q.x * s.x, q.y * s.y) + v * t + Vector2(sin(t * 1.3 + i) * 9, 0) - inv.position * (.75 + .25 * q.z)
			p = inv.position + Vector2(fposmod(p.x, s.x), fposmod(p.y, s.y)); var z := 1.25 if q.z < .75 else 2.5
			draw_rect(Rect2((p / 1.25).round() * 1.25, Vector2(z, z)), Color(1.7, 1.8, 1.9, .8 * k3 * q.z))
	if k17 > .01:
		for i in 16:                                          # 안개: 옅고 납작한 띠가 천천히 흐름
			var q: Vector3 = P[i]; var w := 260.0 + 240 * q.z; var p := Vector2(q.x * (s.x + w), q.y * s.y) + Vector2(14 * q.z * t, 0) - inv.position
			p = inv.position + Vector2(fposmod(p.x, s.x + w) - w * .5, fposmod(p.y, s.y))
			for r in 3: draw_set_transform(p, 0, Vector2(1, .16)); draw_circle(Vector2.ZERO, w * (.5 - r * .12), Color(.62, .6, .78, .028 * k17))
		draw_set_transform(Vector2.ZERO)
