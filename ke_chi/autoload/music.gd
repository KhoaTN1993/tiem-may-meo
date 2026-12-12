extends Node
## Nhạc nền tự soạn và tạo bằng code (không cần file, không lo bản quyền).
## Thang ngũ cung, tiếng gảy như đàn tranh, bass và trống. Hai bài: "menu" (chậm, êm)
## và "game" (vừa phải, êm để tập trung xếp chỉ). Mỗi bài dựng dần qua nhiều khung hình để không giật lúc mở game.
## Nhạc đi qua bus chính nên tắt âm thanh hoặc lúc quảng cáo chạy thì nhạc cũng tắt.

signal track_ready(name: String)

const RATE := 16000
const VOLUME_DB := -11.0
const BUDGET_USEC := 3000  # thời gian dựng nhạc tối đa trong một khung hình

## Ngũ cung (Sol La Đô Rê Mi), bậc 0 = Sol3. Bậc 5 = Sol4, bậc 10 = Sol5.
const SCALE := [0, 2, 5, 7, 9]
const BASE_HZ := 196.0

## Mỗi bài 8 ô nhịp, mỗi ô 8 móc đơn. -1 là nghỉ (nốt trước ngân tiếp).
const SONGS := {
	"menu": {
		"bpm": 84, "decay": 2.4, "len": 1.4, "drums": false, "pad": true, "vol": 0.4,
		"melody": [
			7, -1, 8, -1, 9, -1, 7, -1,
			8, -1, -1, 7, 5, -1, -1, -1,
			6, -1, 7, -1, 8, -1, 6, -1,
			5, -1, -1, -1, -1, -1, 3, -1,
			5, -1, 7, -1, 9, -1, 10, -1,
			9, -1, 8, -1, 7, -1, -1, -1,
			8, -1, 7, -1, 6, -1, 5, -1,
			5, -1, -1, -1, -1, -1, -1, -1,
		],
		"bass": [0, 2, 3, 0, 0, 2, 3, 0],
	},
	"game": {
		"bpm": 96, "decay": 3.2, "len": 1.0, "drums": false, "pad": true, "vol": 0.32,
		"melody": [
			5, -1, 6, 7, -1, -1, 5, -1,
			7, -1, 8, -1, 7, -1, -1, -1,
			6, -1, 5, 3, -1, -1, 5, -1,
			6, -1, -1, -1, -1, -1, -1, -1,
			7, -1, 8, 9, -1, -1, 8, -1,
			7, -1, 6, -1, 5, -1, -1, -1,
			3, -1, 5, -1, 6, -1, 7, -1,
			5, -1, -1, -1, -1, -1, -1, -1,
		],
		"bass": [0, 3, 2, 3, 0, 3, 2, 0],
	},
}

var streams := {}
var current := ""
var _want := ""
var _player: AudioStreamPlayer
var _building := false
var _queue: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.volume_db = VOLUME_DB
	add_child(_player)
	# Trong game gộp, nhạc chỉ dựng khi người chơi mở Kệ chỉ (play() tự xếp hàng dựng).


func enabled() -> bool:
	return GameState.music_on


## Đổi bài. Nếu bài chưa dựng xong thì phát ngay khi xong.
func play(name: String) -> void:
	_want = name
	if not enabled():
		stop()
		return
	if current == name and _player.playing:
		return
	if not streams.has(name):
		if not _queue.has(name):
			_queue.push_front(name)
			_build_next()
		return
	current = name
	_player.stream = streams[name]
	_player.volume_db = -40.0
	_player.play()
	create_tween().tween_property(_player, "volume_db", VOLUME_DB, 0.8)


func stop() -> void:
	current = ""
	_player.stop()


## Bật hoặc tắt nhạc trong cài đặt (âm thanh hiệu ứng vẫn giữ nguyên).
func set_enabled(on: bool) -> void:
	GameState.set_music(on)  # nhạc tiệm vẫn tạm tắt khi đang ở Kệ chỉ
	if on:
		play(_want if _want != "" else "menu")
	else:
		stop()


func is_built(name: String) -> bool:
	return streams.has(name)


func _build_next() -> void:
	if _building:
		return
	while not _queue.is_empty() and streams.has(_queue[0]):
		_queue.pop_front()
	if _queue.is_empty():
		return
	_building = true
	var name: String = _queue.pop_front()
	await _build(name)
	_building = false
	track_ready.emit(name)
	if _want == name and enabled():
		play(name)
	_build_next()


static func hz(degree: int) -> float:
	var oct := floori(degree / 5.0)
	var semis: int = SCALE[posmod(degree, 5)] + oct * 12
	return BASE_HZ * pow(2.0, semis / 12.0)


## Dựng một bài. Dùng được cả không cần cây (khi test) nhờ tham số sync.
func _build(name: String, sync := false) -> void:
	var song: Dictionary = SONGS[name]
	var step := 60.0 / float(song["bpm"]) / 2.0  # độ dài một móc đơn
	var steps: int = song["melody"].size()
	var total := int(round(step * steps * RATE))
	var step_n := float(total) / steps
	var buf := PackedFloat32Array()
	buf.resize(total)
	var t0 := Time.get_ticks_usec()
	var cache := {}

	# giai điệu: tiếng gảy
	for i in steps:
		var d: int = song["melody"][i]
		if d < 0:
			continue
		if not cache.has(d):
			cache[d] = _pluck(hz(d), float(song["len"]), float(song["decay"]))
		_mix(buf, cache[d], int(i * step_n), float(song["vol"]))
		if not sync and Time.get_ticks_usec() - t0 > BUDGET_USEC:
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()

	# bass: hai phách đầu và giữa mỗi ô nhịp
	var bars: int = song["bass"].size()
	for b in bars:
		var root: int = song["bass"][b]
		var f := hz(root) * 0.5
		var hits := [0, 4] if not song["drums"] else [0, 3, 4, 6]
		for h in hits:
			var key := "b%d_%d" % [root, h]
			if not cache.has(key):
				var ln := step * (3.0 if h == 0 or h == 4 else 1.0)
				cache[key] = _bass(f if h != 6 else f * 1.5, ln)
			_mix(buf, cache[key], int((b * 8 + h) * step_n), 0.5)
		if bool(song["pad"]):
			# nền êm: quãng 5 ngân cả ô nhịp
			var pk := "p%d" % root
			if not cache.has(pk):
				cache[pk] = _pad(hz(root + 5) * 0.5, step * 8.0)
			_mix(buf, cache[pk], int(b * 8 * step_n), 0.16)
		if not sync and Time.get_ticks_usec() - t0 > BUDGET_USEC:
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()

	# trống: trống cái phách 1 và 3, trống con phách 2 và 4, phách lẻ là chũm chọe nhẹ
	if bool(song["drums"]):
		var kick := _kick()
		var snare := _noise(0.12, 18.0, 0.9)
		var hat := _noise(0.04, 60.0, 0.5)
		var tom := _tom()
		for i in steps:
			var pos := int(i * step_n)
			match i % 8:
				0, 4:
					_mix(buf, kick, pos, 0.75)
				2, 6:
					_mix(buf, snare, pos, 0.32)
				_:
					_mix(buf, hat, pos, 0.14)
			if i % 16 == 15:
				_mix(buf, tom, pos, 0.4)
			if not sync and Time.get_ticks_usec() - t0 > BUDGET_USEC:
				await get_tree().process_frame
				t0 = Time.get_ticks_usec()

	# đổi sang 16 bit, có giới hạn mềm để không rè
	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in total:
		var v := buf[i]
		v = v / (1.0 + absf(v) * 0.35)
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
		if not sync and i % 2048 == 0 and Time.get_ticks_usec() - t0 > BUDGET_USEC:
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = total
	streams[name] = s


## Cộng một mẫu âm vào bộ đệm, phần thừa quay vòng về đầu để nhạc lặp liền mạch.
static func _mix(buf: PackedFloat32Array, src: PackedFloat32Array, at: int, vol: float) -> void:
	var n := buf.size()
	for i in src.size():
		var k := (at + i) % n
		buf[k] += src[i] * vol


## Tiếng gảy dây: vài hoạ âm tắt dần, hoạ âm cao tắt nhanh hơn.
static func _pluck(f: float, dur: float, decay: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var w := TAU * f / RATE
	for i in n:
		var t := float(i) / RATE
		var att := minf(1.0, t / 0.004)
		var v := sin(w * i) * exp(-t * decay)
		v += sin(w * i * 2.0) * 0.45 * exp(-t * decay * 1.8)
		v += sin(w * i * 3.0) * 0.22 * exp(-t * decay * 2.6)
		v += sin(w * i * 4.0) * 0.1 * exp(-t * decay * 3.5)
		out[i] = v * att * 0.6
	return out


static func _bass(f: float, dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var w := TAU * f / RATE
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.01) * (1.0 - float(i) / n)
		var ph := fmod(w * i / TAU, 1.0)
		var tri := 4.0 * absf(ph - 0.5) - 1.0  # sóng tam giác, ấm hơn sóng vuông
		out[i] = (tri * 0.7 + sin(w * i) * 0.5) * env
	return out


static func _pad(f: float, dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var w := TAU * f / RATE
	for i in n:
		var x := float(i) / n
		var env := sin(PI * x)  # lên rồi xuống, không có tiếng gõ
		out[i] = (sin(w * i) + sin(w * i * 1.5) * 0.6 + sin(w * i * 1.003) * 0.5) * env * 0.4
	return out


static func _kick() -> PackedFloat32Array:
	var n := int(0.22 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 45.0 + 110.0 * exp(-t * 30.0)
		ph += TAU * f / RATE
		out[i] = sin(ph) * exp(-t * 14.0)
	return out


static func _tom() -> PackedFloat32Array:
	var n := int(0.25 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += TAU * (110.0 + 60.0 * exp(-t * 20.0)) / RATE
		out[i] = sin(ph) * exp(-t * 9.0)
	return out


static func _noise(dur: float, decay: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var seed_v := 777
	var prev := 0.0
	for i in n:
		seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
		var r := float(seed_v % 2000) / 1000.0 - 1.0
		var hp := r - prev  # lọc bớt tiếng trầm cho sáng hơn
		prev = r
		out[i] = hp * 0.5 * exp(-float(i) / RATE * decay) * vol
	return out
