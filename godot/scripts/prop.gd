extends Node2D
## One static tile sprite (wall, decoration, sign) placed at its iso foot point; y-sorted with actors.

var TSd: Dictionary
var id := 0
var sc := 1.0
var cave := false
var tx := 0
var ty := 0
var art := ""          # 그림 자리(있으면 그 그림으로)
var art_h := 140.0

func _draw() -> void:
	if art != "" and Art.draw_feet(self, art, Vector2(0, 10), art_h): return
	if cave:
		_draw_cave(); return
	AS.draw_tile(self, TSd, id, Vector2.ZERO, sc)

func _draw_cave() -> void:
	var c := Vector2.ZERO
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(c + Vector2(cos(a)*34, -8 + sin(a)*30))
	pts.append(c + Vector2(34, 4)); pts.append(c + Vector2(-34, 4))
	draw_colored_polygon(pts, Color("#3e3a2c"))
	for i in 5: draw_circle(c + Vector2(-28 + i*14, -22 - sin(i)*14), 7, Color("#4c4636"))
	var hole := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		hole.append(c + Vector2(cos(a)*18, -2 + sin(a)*22))
	hole.append(c + Vector2(18, 4)); hole.append(c + Vector2(-18, 4))
	draw_colored_polygon(hole, Color("#030202"))
	draw_rect(Rect2(-12, 0, 24, 3), Color(.42, .1, .11, .4))
