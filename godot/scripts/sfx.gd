extends Node
## Tiny synthesized sound effects (same recipes as the web build), pre-baked to WAV streams.

const S := {"hit":["square",140,60,.08,.05],"block":["triangle",600,400,.08,.06],"gold":["sine",1200,1600,.07,.05],"pick":["triangle",500,800,.08,.06],
	"equip":["square",300,200,.1,.04],"lvl":["triangle",400,900,.5,.07],"shout":["sawtooth",120,220,.3,.05],"whirl":["sawtooth",300,120,.25,.04],"drink":["sine",300,600,.2,.06]}
var streams := {}
var players: Array = []
var _i := 0

func _ready() -> void:
	for k in S: streams[k] = _bake(S[k])
	for i in 8:
		var p := AudioStreamPlayer.new(); add_child(p); players.append(p)

func _bake(s: Array) -> AudioStreamWAV:
	var rate := 22050; var dur: float = s[3] + .02; var n := int(rate * dur)
	var data := PackedByteArray(); data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var k := minf(1, t / s[3])
		var f: float = s[1] * pow(float(s[2]) / s[1], k)
		ph += f / rate
		var x := fmod(ph, 1.0); var v: float
		match s[0]:
			"square": v = 1.0 if x < .5 else -1.0
			"triangle": v = 4*absf(x - .5) - 1
			"sawtooth": v = 2*x - 1
			_: v = sin(ph * TAU)
		var g: float = s[4] * 3.0 * pow(.001 / s[4], k) if t < s[3] else 0.0
		data.encode_s16(i*2, int(clampf(v * g, -1, 1) * 32000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = rate; w.data = data
	return w

func play(k: String) -> void:
	if not streams.has(k): return
	var p: AudioStreamPlayer = players[_i]; _i = (_i + 1) % players.size()
	p.stream = streams[k]; p.volume_db = linear_to_db(maxf(.001, G.cfg.get("sfx", 8) / 10.0)); p.play()
