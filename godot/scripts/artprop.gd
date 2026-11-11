extends Node2D
## 그림 자리 하나를 바닥 기준으로 세워 그리는 장식 (동굴 벽 바위 덩어리, 야외 가장자리 등). 그림이 없으면 아무것도 안 그림
var id := ""
var fi := 0
var h := 80.0
var flip := false
var tx := 0
var ty := 0

func _draw() -> void:
	if flip: draw_set_transform(Vector2.ZERO, 0, Vector2(-1, 1))
	Art.draw_feet(self, id, Vector2.ZERO, h, Color.WHITE, fi)
