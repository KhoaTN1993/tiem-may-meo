extends CornerGame
## Trò NHỚ SỐ ĐO: khách ghé đọc số đo của mình trong vài giây, rồi số bị che đi.
## Ông chủ hỏi từng chỗ đo, người chơi chọn đúng số trước khi hết giờ. Sai hay hết giờ thì mất một tim.
## Khách sau đọc nhiều chỗ hơn, nhìn ít giây hơn, các số gần nhau hơn.
## Nhớ đúng hết một khách: thêm xu và điểm thân thiết với khách đó (Sổ khách quen).
## Số liệu ở data/corner.json, mục "nho_so_do".

var cfg: Dictionary = {}
var phase := ""             ## "show" (đang đọc số), "ask" (đang hỏi), "wait" (chờ khách sau), "" (dừng)
var served := 0             ## số khách nhớ đúng hết trong lượt
var lives := 3
var customer_id := ""
var items: Array = []       ## [{key, name, value}]
var current := 0            ## đang hỏi chỗ đo thứ mấy
var choices: Array = []     ## các số để chọn cho chỗ đang hỏi
var timer := 0.0            ## giây còn lại của pha hiện tại
var timer_max := 1.0
var friend_gain: Dictionary = {}   ## id khách -> điểm thân thiết được trong lượt

var _cat: CatFigure
var _card: PanelContainer
var _lines: VBoxContainer
var _answers: GridContainer
var _bar: ProgressBar
var _prompt: Label
var _area: VBoxContainer


func _init() -> void:
	game_id = "nho_so_do"
	title = "Nhớ số đo"
	cfg = Data.corner.get("nho_so_do", {})


func _build() -> void:
	_area = VBoxContainer.new()
	_area.add_theme_constant_override("separation", 18)
	add_child(_area)
	var top := UI.hbox(16)
	top.custom_minimum_size = Vector2(0, 470)
	_area.add_child(top)
	_cat = CatFigure.new()
	_cat.custom_minimum_size = Vector2(330, 470)
	top.add_child(_cat)
	_card = UI.panel(Color.WHITE, 40, 5, UI.GOLD)
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_card)
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", 8)
	_card.add_child(_lines)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 26)
	_bar.max_value = 1.0
	_bar.add_theme_stylebox_override("background", UI.style(Color(0, 0, 0, 0.08), 13))
	_bar.add_theme_stylebox_override("fill", UI.style(UI.GOLD, 13))
	_area.add_child(_bar)
	_prompt = UI.label("", 56, UI.TEXT)
	_area.add_child(_prompt)
	_answers = GridContainer.new()
	_answers.columns = 2
	_answers.add_theme_constant_override("h_separation", 24)
	_answers.add_theme_constant_override("v_separation", 24)
	_area.add_child(_answers)
	resized.connect(_place_area)
	_place_area()
	# Mẫu để ông chủ chỉ vào lúc hướng dẫn (lượt thật bắt đầu sau đó).
	var first: Array = GameState.unlocked_customers()
	customer_id = str((first[0] as Dictionary).get("id", "bin")) if not first.is_empty() else "bin"
	_cat.setup_cat(customer_id, true)
	items = [{"name": "Vai", "value": 40}, {"name": "Eo", "value": 70}]
	phase = "show"
	_show_lines()
	phase = ""
	customer_id = ""


func _place_area() -> void:
	var pr := play_rect().grow(-24)
	_area.position = pr.position + Vector2(0, 90)
	_area.size = Vector2(pr.size.x, pr.size.y - 90)


func tutorial_targets() -> Dictionary:
	return {"card": _card, "answers": _answers}


func start_run() -> void:
	super.start_run()
	served = 0
	lives = int(cfg.get("lives", 3))
	friend_gain = {}
	_update_info()
	new_customer()


func _update_info() -> void:
	info.text = "Khách: %d · Tim: %s" % [served, "♥".repeat(maxi(lives, 0))]


## Số chỗ đo khách đọc ở khách thứ served+1.
func item_count() -> int:
	var every := maxi(1, int(cfg.get("items_every", 2)))
	return mini(int(cfg.get("start_items", 2)) + served / every, int(cfg.get("max_items", 5)))


## Các đáp án sai lệch số thật tối đa bao nhiêu cm.
func spread() -> int:
	var every := maxi(1, int(cfg.get("spread_every", 2)))
	return maxi(int(cfg.get("spread_start", 6)) - served / every, int(cfg.get("spread_min", 1)))


func show_seconds() -> float:
	var t := float(cfg.get("show_seconds", 4.5)) + float(cfg.get("show_per_item", 0.6)) * (item_count() - 2)
	t -= float(cfg.get("show_drop", 0.3)) * served
	return maxf(t, float(cfg.get("show_min", 1.8)))


func answer_seconds() -> float:
	var t := float(cfg.get("answer_seconds", 6.0)) - float(cfg.get("answer_drop", 0.3)) * served
	return maxf(t, float(cfg.get("answer_min", 2.8)))


## Khách mới bước vào và đọc số đo.
func new_customer() -> void:
	var pool := GameState.unlocked_customers()
	var ids: Array = []
	for c: Dictionary in pool:
		var cid := str(c.get("id", ""))
		if cid != customer_id:
			ids.append(cid)
	if ids.is_empty():
		for c: Dictionary in Data.customers:
			ids.append(str(c.get("id", "")))
	customer_id = str(ids.pick_random())
	_cat.setup_cat(customer_id, true)
	_cat.set_mood("")
	_cat.bounce()
	var all: Array = (cfg.get("measures", []) as Array).duplicate()
	all.shuffle()
	items = []
	for m: Dictionary in all.slice(0, item_count()):
		items.append({"key": str(m["key"]), "name": str(m["name"]), "value": randi_range(int(m["min"]), int(m["max"]))})
	current = 0
	phase = "show"
	timer_max = show_seconds()
	timer = timer_max
	_prompt.text = "Nhớ kỹ nhé!"
	_clear_answers()
	_show_lines()
	Audio.play("bell")


func _show_lines() -> void:
	for c in _lines.get_children():
		c.queue_free()
	var head := UI.label(str(Data.cat(customer_id).get("name", "")) + ":", 40, UI.GOLD.darkened(0.25), HORIZONTAL_ALIGNMENT_LEFT)
	_lines.add_child(head)
	for i in items.size():
		var it: Dictionary = items[i]
		var text := ""
		var color := UI.TEXT
		if phase == "show":
			text = "%s %d cm" % [it["name"], int(it["value"])]
		elif i < current:
			text = "%s %d cm ✓" % [it["name"], int(it["value"])]
			color = UI.GREEN.darkened(0.2)
		elif i == current:
			text = "%s ? cm" % it["name"]
			color = UI.ROSE
		else:
			text = "%s ? cm" % it["name"]
			color = UI.GREY.darkened(0.2)
		_lines.add_child(UI.label(text, 50, color, HORIZONTAL_ALIGNMENT_LEFT))


func _clear_answers() -> void:
	for c in _answers.get_children():
		c.queue_free()


## Hết giờ đọc: che số, bắt đầu hỏi.
func start_asking() -> void:
	phase = "ask"
	current = 0
	_ask()


func _ask() -> void:
	var it: Dictionary = items[current]
	var value := int(it["value"])
	var n := int(cfg.get("choices", 3))
	if served >= int(cfg.get("four_choices_from", 4)):
		n += 1
	var sp := spread()
	choices = [value]
	var tries := 0
	while choices.size() < n and tries < 100:
		tries += 1
		var off := randi_range(1, sp) * (1 if randf() < 0.5 else -1)
		if tries > 40:
			off = randi_range(1, sp + 3) * (1 if randf() < 0.5 else -1)
		var v := value + off
		if not choices.has(v):
			choices.append(v)
	choices.shuffle()
	_prompt.text = "%s bao nhiêu?" % it["name"]
	timer_max = answer_seconds()
	timer = timer_max
	_clear_answers()
	for v: int in choices:
		var b := UI.button("%d cm" % v, UI.BLUE, 56, 150)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(answer.bind(v))
		_answers.add_child(b)
	_show_lines()


## Chọn một số. Trả true nếu đúng.
func answer(value: int) -> bool:
	if not running or paused or phase != "ask":
		return false
	var it: Dictionary = items[current]
	if value == int(it["value"]):
		Audio.play("ting")
		UI.buzz(true)
		current += 1
		if current >= items.size():
			_customer_done()
		else:
			say("Đúng rồi!", UI.GREEN)
			_ask()
		return true
	_miss("Sai rồi! %s là %d cm" % [it["name"], int(it["value"])])
	return false


func _miss(text: String) -> void:
	lives -= 1
	phase = ""
	_show_lines()
	say(text, UI.ROSE)
	_cat.set_mood("sad")
	Audio.play("oops")
	UI.buzz(false)
	_clear_answers()
	_update_info()
	if lives <= 0:
		offer_continue("Hết tim rồi", "Xem quảng cáo: thêm 1 tim", "nho_so_do_life", _extra_life)
	else:
		_next_after(1.2)


func _extra_life() -> void:
	lives = 1
	_update_info()
	say("Thêm 1 tim!", UI.GOLD)
	_next_after(0.6)


func _customer_done() -> void:
	served += 1
	phase = ""
	_cat.set_mood("happy")
	_clear_answers()
	_show_lines()
	var cap := int(cfg.get("friend_cap", 3))
	var total := 0
	for v: Variant in friend_gain.values():
		total += int(v)
	if total < cap and Data.friends.get("friends", {}).has(customer_id):
		friend_gain[customer_id] = int(friend_gain.get(customer_id, 0)) + int(cfg.get("friend_points", 1))
	_prompt.text = "Khách vui lắm!"
	say("Nhớ đúng hết!", UI.GREEN)
	UI.sparkle(self, _card.get_global_rect().get_center() - get_global_rect().position, Color("#ffd54a"), 30)
	Audio.play("star")
	_update_info()
	_next_after(1.0)


## Nghỉ một chút rồi mời khách sau (đếm trong _process, nên mở Cách chơi giữa chừng vẫn chạy tiếp được).
func _next_after(sec: float) -> void:
	phase = "wait"
	timer_max = sec
	timer = sec


func collect_rewards() -> Dictionary:
	var coins := 0
	for i in served:
		coins += int(cfg.get("coins_per_customer", 4)) + int(cfg.get("coins_per_level", 1)) * i
	var lines: Array = ["Nhớ đúng số đo cho %d khách" % served]
	if coins > 0:
		lines.append("+%d xu" % coins)
	for cid: String in friend_gain:
		var up := Friends.add_points(cid, int(friend_gain[cid]))
		var name := str(Data.cat(cid).get("name", cid))
		if up > 0:
			lines.append("%s thêm thân với tiệm: lên %d tim!" % [name, up])
		else:
			lines.append("%s +%d điểm thân thiết" % [name, int(friend_gain[cid])])
	friend_gain = {}
	if served > 0:
		Daily.note_corner("nho_so_do", served)
	Friends.updated.emit()
	GameState.save()
	return {"score": served, "lines": lines, "coins": coins}


func _process(delta: float) -> void:
	if not running or paused or phase == "":
		return
	timer = maxf(timer - delta, 0.0)
	_bar.value = 0.0 if phase == "wait" else timer / maxf(timer_max, 0.01)
	if timer <= 0.0:
		if phase == "wait":
			new_customer()
		elif phase == "show":
			start_asking()
		elif phase == "ask":
			var it: Dictionary = items[current]
			_miss("Hết giờ! %s là %d cm" % [it["name"], int(it["value"])])
