extends Control
## 지역 이동 로딩 카드: 막 그림(select_bg_a#) + 지역 이름 + 팁 한 줄, 짧게 보였다가 사라짐
var t := 9.0
var title := ""
var tip := ""
var act := 1
const TIPS := ["두 번 누르면 아이템을 바로 옮길 수 있습니다.", "참은 참 가방에 넣어야 효과가 납니다.", "보석과 룬은 주우면 재료 주머니로 들어갑니다.",
	"공격 버튼 왼쪽 위 작은 버튼으로 기본 공격 기술을 고를 수 있습니다.", "무기 두 벌이 공격 기술을 따로 기억합니다.", "꺼진 화로에 불을 붙이면 마을에서 바로 돌아올 수 있습니다.",
	"초록 화살표는 지금 낀 장비보다 좋다는 뜻입니다.", "잠근 아이템은 일괄 판매와 두 번 눌러 팔기에서 빠집니다."]

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func show_for(name_: String, act_: int) -> void:
	title = name_; act = clampi(act_, 1, 5); tip = TIPS[randi() % TIPS.size()]; t = 0.0; visible = true

func _process(dt: float) -> void:
	if t > 1.2: visible = false; return
	t += dt; queue_redraw()

func _draw() -> void:
	var a := 1.0 if t < .55 else clampf(1.0 - (t - .55) / .6, 0, 1)
	var R := Rect2(Vector2.ZERO, size)
	draw_rect(R, Color(0, 0, 0, a))
	if Art.has("select_bg_a%d" % act): Art.draw(self, "select_bg_a%d" % act, R, Color(1, 1, 1, a * .8))
	var f: Font = Art.font
	var fs := int(size.y * .08)
	var w := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(f, Vector2((size.x - w) / 2, size.y * .48), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, a))
	draw_string(f, Vector2((size.x - w) / 2, size.y * .48), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(.95, .8, .5, a))
	var fs2 := int(size.y * .04)
	var w2 := f.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
	draw_string(f, Vector2((size.x - w2) / 2, size.y * .9), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(.8, .75, .65, a))
