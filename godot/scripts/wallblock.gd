extends Node2D
## 던전 벽 한 칸: 정면 벽 질감(가로로 이어지는 그림 자리)을 쿼터뷰 벽면 두 방향에 입히고, 윗면은 어둡게 덮는다
var id := ""
var tx := 0
var ty := 0
var face_s := false     # +y 쪽(화면 왼쪽 아래) 벽면이 보임
var face_e := false     # +x 쪽(화면 오른쪽 아래) 벽면이 보임
const IW := 32.0
const IH := 16.0
const HH := 92.0
const REP := 4.0        # 벽 질감 한 장이 덮는 칸 수

func _ready() -> void: texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _draw() -> void:
	var t := Art.tex(id)
	if t == null: return
	var L := Vector2(-IW, 0); var B := Vector2(0, IH); var R := Vector2(IW, 0); var T := Vector2(0, -IH)
	var up := Vector2(0, -HH)
	if face_s:
		var u0 := float(tx) / REP
		draw_colored_polygon(PackedVector2Array([L + up, B + up, B, L]), Color(.78, .76, .74),
			PackedVector2Array([Vector2(u0, 0), Vector2(u0 + 1.0 / REP, 0), Vector2(u0 + 1.0 / REP, 1), Vector2(u0, 1)]), t)
	if face_e:
		var u1 := float(ty) / REP
		draw_colored_polygon(PackedVector2Array([B + up, R + up, R, B]), Color(1, .98, .95),
			PackedVector2Array([Vector2(u1, 0), Vector2(u1 + 1.0 / REP, 0), Vector2(u1 + 1.0 / REP, 1), Vector2(u1, 1)]), t)
	draw_colored_polygon(PackedVector2Array([T + up, R + up, B + up, L + up]), Color(.07, .06, .05))
