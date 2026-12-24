extends Sprite2D
## 도트 소품 하나(한 장으로 묶은 px_props에서 잘라 씀 → 한꺼번에 그려져 가벼움). 위치 = 차지한 자리의 가운데
var tx := 0
var ty := 0
var tall := false
var n := 1
var r0 := Rect2()
var ph := 0.0

func _process(_dt: float) -> void:
	region_rect.position.x = r0.position.x + r0.size.x * (int(G.time * 9 + ph) % n)
