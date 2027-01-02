extends Node
## 인물 목소리: res://audio/voice/<글의 md5 앞 10자리>.ogg. 글로 찾으므로 대사를 고치면 그 줄은 소리가 안 남(다시 뽑아야 함)
## 대본·배역·감정은 저장소 voice/ 폴더. 한 번에 한 사람만 말함: 대화창 > 우두머리 > 혼잣말
var p: AudioStreamPlayer
var lv := 0            # 0 없음 1 혼잣말 2 우두머리 3 대화창·이야기
var duck := 0.0        # 배경 음악을 얼마나 줄일지 0~1 (music.gd, pxstory.gd 가 봄)
var far := 0.0         # 혼잣말: 멀수록 작게(dB)
var when := {}         # 글 → 마지막으로 말한 시각
var said: Array = []   # 점검용
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; p = AudioStreamPlayer.new(); add_child(p)
static func path(t: String) -> String: return "res://audio/voice/%s.ogg" % t.md5_text().left(10)
func has(t: String) -> bool: return ResourceLoader.exists(path(t))
func on() -> bool: return int(G.cfg.get("vo", 8)) > 0
func _db() -> float: return linear_to_db(maxf(.001, int(G.cfg.get("vo", 8)) / 10.0)) + 3.0 - far
## 말한 길이(초)를 돌려줌. 소리가 없거나 꺼져 있으면 0
func say(t: String, level := 3) -> float:
	if level < lv and p.playing: return 0.0
	if not on() or not has(t):
		if level >= 3: stop()
		return 0.0
	far = 0.0; p.stream = load(path(t)); p.volume_db = _db(); p.play(); lv = level; when[t] = Time.get_ticks_msec() / 1000.0; said.append(t); return p.stream.get_length()
func stop(level := 3) -> void:
	if lv <= level: p.stop(); lv = 0
func recent(t: String, sec := 60.0) -> bool: return Time.get_ticks_msec() / 1000.0 - float(when.get(t, -999.0)) < sec
func _process(dt: float) -> void:
	if not p.playing: lv = 0
	else: p.volume_db = _db()
	duck = move_toward(duck, (1.0 if lv >= 2 else .5) if lv > 0 else 0.0, dt * (4.0 if lv > 0 else 1.2))
