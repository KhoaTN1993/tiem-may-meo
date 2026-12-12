extends Node
## Nhạc nền và tiếng động.
## Chưa có file thì tự tạo tiếng bíp đơn giản. Thả file .ogg (hoặc .wav) trùng tên vào
## assets/audio/ là game dùng file thật, ví dụ assets/audio/ting.ogg.
## Nhạc nền: assets/audio/music.ogg, dịp Tết dùng music_tet.ogg (chưa có thì im lặng).
## Nhạc và tiếng hiện có đều do tools/audio/make_audio.py tự tổng hợp.

const RATE := 22050
const SOUNDS: Array[String] = ["click", "ting", "oops", "star", "coin", "bell", "confetti", "sew", "music", "music_tet"]
## Tiếng lặp liên tục.
const LOOPING: Array[String] = ["sew", "music", "music_tet"]

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _loop: AudioStreamPlayer
## Bài nhạc nền đang dùng ("music", hoặc "music_tet" trong dịp Tết).
var _music_name := "music"
## true khi mini-game đang phát nhạc riêng (Kệ chỉ dùng autoload Music): tạm tắt nhạc tiệm.
var _suspended := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -8.0
	add_child(_music)
	_music.finished.connect(_on_music_finished)
	_loop = AudioStreamPlayer.new()
	_loop.volume_db = -6.0
	add_child(_loop)

	_streams = {
		"click": _tone([1200.0], 0.06, 40.0, 0.35),
		"ting": _tone([1568.0, 2093.0], 0.16, 7.0, 0.4),
		"oops": _tone([392.0, 311.0, 233.0], 0.12, 5.0, 0.25, true),
		"star": _tone([1319.0, 1760.0], 0.12, 9.0, 0.4),
		"coin": _tone([988.0, 1319.0], 0.12, 8.0, 0.4),
		"bell": _tone([1319.0, 1047.0], 0.3, 5.0, 0.35),
		"confetti": _noise(0.5),
		"sew": _sew_loop(),
	}
	for sound: String in SOUNDS:
		for ext: String in ["ogg", "wav", "mp3"]:
			var path := "res://assets/audio/%s.%s" % [sound, ext]
			if ResourceLoader.exists(path):
				var stream: AudioStream = load(path)
				if LOOPING.has(sound) and "loop" in stream:
					stream.set("loop", true)
				_streams[sound] = stream
				break
	refresh_music()


func play(sound: String) -> void:
	if not GameState.sfx_on or not _streams.has(sound):
		return
	for p in _pool:
		if not p.playing:
			p.stream = _streams[sound]
			p.play()
			return


## Tiếng lặp lại (máy may) cho tới khi gọi loop_stop().
func loop_start(sound: String) -> void:
	if not GameState.sfx_on or not _streams.has(sound) or _loop.playing:
		return
	_loop.stream = _streams[sound]
	_loop.play()


func loop_stop() -> void:
	_loop.stop()


func refresh_music() -> void:
	var name := _music_name if _streams.has(_music_name) else "music"
	if GameState.music_on and not _suspended and _streams.has(name):
		if not _music.playing or _music.stream != _streams[name]:
			_music.stream = _streams[name]
			_music.play()
	else:
		_music.stop()


## Đổi bài nhạc nền (ví dụ "music_tet" trong dịp Tết). Bài chưa có file thì dùng "music".
func use_music(name: String) -> void:
	if _music_name == name:
		return
	_music_name = name
	refresh_music()


## Tạm tắt (true) hoặc bật lại (false) nhạc nền của tiệm.
func suspend_music(on: bool) -> void:
	_suspended = on
	refresh_music()


func _on_music_finished() -> void:
	if GameState.music_on and not _suspended:
		_music.play()


# ---------- Tạo tiếng đơn giản ----------

func _tone(freqs: Array, dur: float, decay: float, vol: float, square := false) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var n := int(dur * RATE)
	for f: float in freqs:
		for i in n:
			var t := float(i) / RATE
			var env := exp(-t * decay) * minf(1.0, t * 300.0)
			var s := sin(TAU * f * t)
			if square:
				s = signf(s) * 0.6
			samples.append(s * env * vol)
	return _wav(samples, false)


func _noise(dur: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for i in int(dur * RATE):
		var t := float(i) / RATE
		samples.append(randf_range(-1.0, 1.0) * exp(-t * 7.0) * 0.25)
	return _wav(samples, false)


func _sew_loop() -> AudioStreamWAV:
	# 0,2 giây, các tần số chia hết để vòng lặp liền mạch.
	var samples := PackedFloat32Array()
	for i in int(0.2 * RATE):
		var t := float(i) / RATE
		var s := signf(sin(TAU * 110.0 * t)) * 0.12 * (0.6 + 0.4 * sin(TAU * 25.0 * t))
		samples.append(s)
	return _wav(samples, true)


func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w
