extends Node
## Tiếng động của Kệ chỉ, tự tạo bằng code. Bật/tắt theo cài đặt Tiếng động của tiệm.
## Âm thanh tự tạo bằng code (không cần file), để bản đầu nhẹ và không lo bản quyền.

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	_streams["pick"] = _tone([660.0], 0.07, 0.35)
	_streams["drop"] = _tone([520.0, 780.0], 0.09, 0.35)
	_streams["error"] = _tone([180.0], 0.12, 0.3)
	_streams["done"] = _tone([784.0, 988.0, 1175.0], 0.18, 0.3)
	_streams["win"] = _tone([523.0, 659.0, 784.0, 1047.0], 0.45, 0.3)
	_streams["coin"] = _tone([1319.0, 1568.0], 0.12, 0.25)
	for _i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(name: String) -> void:
	if not GameState.sfx_on or not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.play()


## Một chuỗi nốt ngắn nối nhau, có tắt dần.
func _tone(freqs: Array, dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var per := int(rate * dur / freqs.size())
	var bytes := PackedByteArray()
	bytes.resize(per * freqs.size() * 2)
	var idx := 0
	for f in freqs:
		for i in per:
			var tt := float(i) / rate
			var env := pow(1.0 - float(i) / per, 2.0)
			var v := sin(TAU * float(f) * tt) * env * vol
			bytes.encode_s16(idx, int(clampf(v, -1.0, 1.0) * 32767.0))
			idx += 2
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = bytes
	return s
