extends Control
## Hauptbildschirm: Werte oben, Ritter in der Mitte, Knöpfe unten.
## Dazu Fenster für Rucksack, Händler, Tagebuch und Testmodus.
## Die Oberfläche wird hier im Code gebaut, damit alles an einer Stelle steht.

const PetView := preload("res://scripts/pet.gd")

const BG_DAY := Color(0.11, 0.08, 0.18)
const BG_NIGHT := Color(0.04, 0.03, 0.08)
const TEXT_COLOR := Color(0.95, 0.93, 1.0)
const GOLD_COLOR := Color(1.0, 0.85, 0.4)
const BAR_COLORS := {
	"hp": Color(0.95, 0.30, 0.30),
	"hunger": Color(1.0, 0.70, 0.35),
	"mood": Color(1.0, 0.50, 0.70),
	"energy": Color(0.45, 0.85, 1.0),
}

var _bg: TextureRect
var _shade: ColorRect
var _shown_area := ""
var _title: Label
var _info: Label
var _gear_info: Label
var _warning: Label
var _bars := {}
var _bar_values := {}
var _pet: PetView
var _bubble: Label
var _bubble_tween: Tween
var _btn_feed: Button
var _btn_play: Button
var _btn_sleep: Button
var _btn_revive: Button
var _btn_bag: Button
var _btn_log: Button
var _btn_merchant: Button

# Fenster
var _overlay: Control
var _panel_title: Label
var _panel_content: VBoxContainer
var _panel_kind := ""
var _selection := {}   # {"kind": "bag"/"equip"/"shop", "index": int, "slot": String}


func _ready() -> void:
	theme = _make_theme()
	_build_ui()
	Game.event_happened.connect(_on_event)
	Game.state_changed.connect(_on_state_changed)
	_pet.fight_finished.connect(_on_fight_finished)
	if Game.welcome_message != "":
		_say(Game.welcome_message)
	_refresh()
	if Game.unread_events > 0 and Game.count_new_log() > 0:
		_open_panel("log")


func _process(_delta: float) -> void:
	_refresh()


# --- Aufbau -----------------------------------------------------------------

func _build_ui() -> void:
	var base := ColorRect.new()
	base.color = BG_DAY
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	# Hintergrundbild des aktuellen Gebiets, füllt den Bildschirm (Ränder werden abgeschnitten)
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	# Abdunkelung, damit Text lesbar bleibt (nachts dunkler)
	_shade = ColorRect.new()
	_shade.color = Color(BG_NIGHT, 0.35)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	# Kopfzeile: Name in der Mitte, Test-Knopf rechts
	var header := HBoxContainer.new()
	root.add_child(header)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 100
	header.add_child(spacer)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 46)
	header.add_child(_title)
	var test_btn := Button.new()
	test_btn.text = "Test"
	test_btn.custom_minimum_size = Vector2(100, 56)
	test_btn.focus_mode = Control.FOCUS_NONE
	test_btn.add_theme_font_size_override("font_size", 24)
	test_btn.pressed.connect(func(): _open_panel("test"))
	header.add_child(test_btn)

	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_font_size_override("font_size", 26)
	root.add_child(_info)

	_gear_info = Label.new()
	_gear_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gear_info.add_theme_font_size_override("font_size", 24)
	_gear_info.add_theme_color_override("font_color", GOLD_COLOR)
	root.add_child(_gear_info)

	_warning = Label.new()
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning.add_theme_font_size_override("font_size", 28)
	_warning.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	_warning.text = "Ein Boss ist in der Nähe! Er kommt um %d:00 Uhr." % Game.BOSS_HOUR
	_warning.visible = false
	root.add_child(_warning)

	# Werte
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	root.add_child(stats)
	_add_stat(stats, "hp", "Leben")
	_add_stat(stats, "hunger", "Sattheit")
	_add_stat(stats, "mood", "Laune")
	_add_stat(stats, "energy", "Energie")

	# Bühne + Sprechblase
	var pet_area := Control.new()
	pet_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(pet_area)

	_pet = PetView.new()
	_pet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pet.tapped.connect(func(): _act(Game.pet()))
	_pet.merchant_tapped.connect(func(): _open_panel("merchant"))
	pet_area.add_child(_pet)

	_bubble = Label.new()
	_bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bubble.offset_top = 10
	_bubble.offset_bottom = 120
	_bubble.add_theme_font_size_override("font_size", 32)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.modulate.a = 0.0
	pet_area.add_child(_bubble)

	# Knöpfe: Pflege
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 14)
	root.add_child(row1)
	_btn_feed = _add_button(row1, "Füttern", func(): _act(Game.feed()), 110)
	_btn_play = _add_button(row1, "Trainieren", _on_play, 110)
	_btn_sleep = _add_button(row1, "Schlafen", func(): _act(Game.toggle_sleep()), 110)
	_btn_revive = _add_button(row1, "Neues Leben schenken", _on_revive, 110)

	# Knöpfe: Rucksack, Tagebuch, Händler
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	root.add_child(row2)
	_btn_bag = _add_button(row2, "Rucksack", func(): _open_panel("bag"), 86)
	_btn_log = _add_button(row2, "Tagebuch", func(): _open_panel("log"), 86)
	_btn_merchant = _add_button(row2, "Händler", func(): _open_panel("merchant"), 86)

	_build_overlay()


func _add_stat(parent: Control, key: String, label_text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 150
	label.add_theme_font_size_override("font_size", 28)
	row.add_child(label)

	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.show_percentage = false
	bar.custom_minimum_size.y = 28
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.35)
	bg.set_corner_radius_all(14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = BAR_COLORS[key]
	fill.set_corner_radius_all(14)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)

	var value := Label.new()
	value.custom_minimum_size.x = 64
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 28)
	row.add_child(value)

	_bars[key] = bar
	_bar_values[key] = value


func _add_button(parent: Control, text: String, on_press: Callable, height := 110) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = height
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.clip_text = true
	btn.pressed.connect(on_press)
	parent.add_child(btn)
	return btn


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 30
	t.set_color("font_color", "Label", TEXT_COLOR)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 8)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(24)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		match state:
			"normal":
				sb.bg_color = Color(0.30, 0.22, 0.48, 0.95)
			"hover":
				sb.bg_color = Color(0.36, 0.27, 0.56, 0.95)
			"pressed":
				sb.bg_color = Color(0.48, 0.38, 0.72)
			"disabled":
				sb.bg_color = Color(0.20, 0.16, 0.30, 0.85)
		t.set_stylebox(state, "Button", sb)
	t.set_color("font_color", "Button", TEXT_COLOR)
	t.set_color("font_hover_color", "Button", TEXT_COLOR)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	t.set_font_size("font_size", "Button", 30)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.09, 0.07, 0.14, 0.97)
	panel.set_corner_radius_all(28)
	panel.set_border_width_all(3)
	panel.border_color = Color(0.45, 0.35, 0.65)
	panel.set_content_margin_all(26)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t


# --- Laufzeit ---------------------------------------------------------------

func _refresh() -> void:
	var values := {"hp": Game.hp, "hunger": Game.hunger, "mood": Game.mood, "energy": Game.energy}
	for key in values:
		_bars[key].value = values[key]
		_bar_values[key].text = str(int(ceil(values[key])))

	if _shown_area != Game.area:
		_shown_area = Game.area
		_bg.texture = Areas.texture(Game.area)

	var lives_text := "" if Game.lives <= 1 else " (%d. Leben)" % Game.lives
	_title.text = Game.pet_name + lives_text
	_info.text = "%s  ·  Alter %s" % [Areas.display_name(Game.area), Game.get_age_text()]
	_gear_info.text = "Gold %d  ·  Angriff %d  ·  Verteidigung %d" % [Game.gold, Game.get_attack(), Game.get_defense()]

	_warning.visible = Game.boss_near() and Game.alive
	if _warning.visible:
		_warning.modulate.a = 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() / 400.0))
	var condition := Game.get_condition()
	_pet.condition = "ok" if _pet.is_fighting() and condition == "dead" else condition
	_pet.show_merchant = Game.merchant_here()

	var alive := Game.alive
	_btn_feed.visible = alive
	_btn_play.visible = alive
	_btn_sleep.visible = alive
	_btn_revive.visible = not alive and not _pet.is_fighting()
	_btn_feed.disabled = Game.sleeping
	_btn_play.disabled = Game.sleeping
	_btn_sleep.text = "Aufwecken" if Game.sleeping else "Schlafen"
	_btn_merchant.disabled = not Game.merchant_here()
	var new_entries := _count_new_log()
	_btn_log.text = "Tagebuch (%d)" % new_entries if new_entries > 0 else "Tagebuch"
	var dark := 0.7 if Game.sleeping else (0.6 if not alive else 0.35)
	_shade.color.a = lerpf(_shade.color.a, dark, 0.08)

	if _panel_kind == "merchant" and not Game.merchant_here():
		_close_panel()


func _count_new_log() -> int:
	return Game.count_new_log()


func _on_state_changed() -> void:
	if _panel_kind != "":
		_render_panel()


func _on_event(event: Dictionary) -> void:
	if not event.get("live", false):
		return
	match event["type"]:
		"fight":
			_close_panel()
			var enemy_name: String = Enemies.get_enemy(event["enemy"])["name"]
			_say("%s greift an!" % enemy_name)
			_pet.play_fight(event)
		"area":
			_say("Ich ziehe weiter... %s." % Areas.display_name(Game.area))
		"merchant":
			_say("Ein Händler ist aufgetaucht!")
		"boss_warning":
			_say("Mein Gott... ich spüre etwas Großes. Ein Boss ist in der Nähe!", 4.0)
		"item":
			var full := not Game.inventory.has(event["item"])
			_say("Gefunden: %s%s" % [Items.display_name(event["item"]), " (kein Platz!)" if full else ""])


func _on_fight_finished(result: Dictionary) -> void:
	if result["won"]:
		var text := "Sieg! −%d Leben, +%d Gold" % [result["damage"], result["gold"]]
		if result["item"] != "":
			text += "\nBeute: %s" % Items.display_name(result["item"])
		_say(text, 3.5)
	else:
		_say("Dein Ritter ist gefallen...", 4.0)


func _on_play() -> void:
	var mood_before := Game.mood
	var message := Game.play()
	if Game.mood > mood_before:
		_pet.perform(["attack1", "attack2"] as Array[String])
		_say(message)
	else:
		_act(message)


func _on_revive() -> void:
	Game.revive()
	_pet.bounce()
	_say("Ich... lebe wieder?")


func _act(message: String) -> void:
	if message == "":
		return
	_pet.bounce()
	_say(message)


func _say(message: String, duration := 1.8) -> void:
	_bubble.text = message
	if _bubble_tween:
		_bubble_tween.kill()
	_bubble.modulate.a = 1.0
	_bubble_tween = create_tween()
	_bubble_tween.tween_interval(duration)
	_bubble_tween.tween_property(_bubble, "modulate:a", 0.0, 0.6)


# --- Fenster ----------------------------------------------------------------

func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = 60
	panel.offset_bottom = -40
	_overlay.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)

	_panel_title = Label.new()
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_title.add_theme_font_size_override("font_size", 42)
	box.add_child(_panel_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	_panel_content = VBoxContainer.new()
	_panel_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_content.add_theme_constant_override("separation", 16)
	scroll.add_child(_panel_content)

	var close := Button.new()
	close.text = "Schließen"
	close.custom_minimum_size.y = 96
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(_close_panel)
	box.add_child(close)


func _open_panel(kind: String) -> void:
	_panel_kind = kind
	_selection = {}
	_overlay.visible = true
	_render_panel()


func _close_panel() -> void:
	if _panel_kind == "log":
		Game.mark_log_seen()
	_panel_kind = ""
	_overlay.visible = false


func _render_panel() -> void:
	for child in _panel_content.get_children():
		child.queue_free()
	match _panel_kind:
		"bag":
			_panel_title.text = "Rucksack"
			_render_bag()
		"merchant":
			_panel_title.text = "Händler"
			_render_merchant()
		"log":
			_panel_title.text = "Tagebuch"
			_render_log()
		"test":
			_panel_title.text = "Testmodus"
			_render_test()


func _label(text: String, size := 28, color := TEXT_COLOR) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	_panel_content.add_child(l)
	return l


func _slot(parent: Control, id: String, empty_text: String, selected: bool, on_press: Callable, caption := "") -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(120, 130)
	btn.focus_mode = Control.FOCUS_NONE
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if id != "":
		btn.icon = Items.icon(id)
	else:
		btn.text = empty_text
		btn.add_theme_font_size_override("font_size", 22)
	if selected:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.55, 0.42, 0.85)
		sb.set_corner_radius_all(24)
		sb.set_border_width_all(4)
		sb.border_color = GOLD_COLOR
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
	btn.pressed.connect(on_press)
	box.add_child(btn)
	if caption != "":
		var cap := Label.new()
		cap.text = caption
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_theme_font_size_override("font_size", 22)
		cap.add_theme_color_override("font_color", GOLD_COLOR)
		box.add_child(cap)


func _select_if(id: String, sel: Dictionary) -> void:
	if id != "":
		_select(sel)


func _select(sel: Dictionary) -> void:
	_selection = {} if _selection == sel else sel
	_render_panel()


func _action_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_panel_content.add_child(row)
	return row


func _action(row: Control, text: String, on_press: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = 90
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 26)
	btn.pressed.connect(func():
		var msg: String = on_press.call()
		_selection = {}
		if msg != "":
			_say(msg)
		_render_panel())
	row.add_child(btn)


func _item_details(id: String) -> void:
	var it := Items.get_item(id)
	_label("%s  (%s)" % [it["name"], Items.TYPE_NAMES.get(it["type"], "")], 32, GOLD_COLOR)
	_label(it["desc"], 26)


func _render_bag_slots(selectable_kind: String, show_prices := false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_panel_content.add_child(row)
	for i in range(Game.INVENTORY_SIZE):
		var id: String = Game.inventory[i] if i < Game.inventory.size() else ""
		var sel := {"kind": selectable_kind, "index": i}
		var caption := ""
		if show_prices and id != "":
			caption = "%d Gold" % Game.sell_price(id)
		_slot(row, id, "leer", _selection == sel, _select_if.bind(id, sel), caption)


func _render_bag() -> void:
	_label("Gold: %d   ·   Angriff %d   ·   Verteidigung %d" % [Game.gold, Game.get_attack(), Game.get_defense()], 26, GOLD_COLOR)
	_label("Ausrüstung", 30)
	var eq := HBoxContainer.new()
	eq.add_theme_constant_override("separation", 12)
	_panel_content.add_child(eq)
	for slot in ["weapon", "armor"]:
		var id: String = Game.weapon if slot == "weapon" else Game.armor
		var sel := {"kind": "equip", "slot": slot}
		var slot_name := "Waffe" if slot == "weapon" else "Rüstung"
		_slot(eq, id, "leer", _selection == sel, _select_if.bind(id, sel), slot_name)
	_label("Rucksack (%d/%d)" % [Game.inventory.size(), Game.INVENTORY_SIZE], 30)
	_render_bag_slots("bag")

	if _selection.is_empty():
		_label("Tippe auf einen Gegenstand.", 24, Color(1, 1, 1, 0.6))
		return
	if _selection["kind"] == "equip":
		var slot: String = _selection["slot"]
		var id: String = Game.weapon if slot == "weapon" else Game.armor
		_item_details(id)
		var row := _action_row()
		_action(row, "Ablegen", func(): return Game.unequip(slot))
	elif _selection["kind"] == "bag" and _selection["index"] < Game.inventory.size():
		var index: int = _selection["index"]
		var id: String = Game.inventory[index]
		_item_details(id)
		var row := _action_row()
		match Items.get_item(id)["type"]:
			"food", "potion":
				_action(row, "Benutzen", func(): return Game.use_item(index))
			"weapon", "armor":
				_action(row, "Ausrüsten", func(): return Game.use_item(index))
		if Game.merchant_here():
			_action(row, "Verkaufen (%d)" % Game.sell_price(id), func(): return Game.sell_item(index))
		_action(row, "Wegwerfen", func(): return Game.drop_item(index))


func _render_merchant() -> void:
	if not Game.merchant_here():
		_label("Gerade ist kein Händler da.")
		return
	var minutes := int((Game.merchant_until - Game.now()) / 60.0)
	_label("„Was darf's sein, Ritter?“  Er bleibt noch %d Min." % maxi(1, minutes), 26)
	_label("Dein Gold: %d" % Game.gold, 28, GOLD_COLOR)
	_label("Angebot", 30)
	var shop := HBoxContainer.new()
	shop.add_theme_constant_override("separation", 12)
	_panel_content.add_child(shop)
	for i in range(3):
		var id: String = Game.merchant_stock[i] if i < Game.merchant_stock.size() else ""
		var sel := {"kind": "shop", "index": i}
		var caption := "%d Gold" % Game.buy_price(id) if id != "" else "verkauft"
		_slot(shop, id, "–", _selection == sel, _select_if.bind(id, sel), caption)
	_label("Dein Rucksack (verkaufen)", 30)
	_render_bag_slots("sell", true)

	if _selection.is_empty():
		_label("Tippe auf einen Gegenstand.", 24, Color(1, 1, 1, 0.6))
		return
	var index: int = _selection["index"]
	if _selection["kind"] == "shop" and index < Game.merchant_stock.size():
		var id: String = Game.merchant_stock[index]
		_item_details(id)
		var row := _action_row()
		_action(row, "Kaufen (%d Gold)" % Game.buy_price(id), func(): return Game.buy_item(index))
	elif _selection["kind"] == "sell" and index < Game.inventory.size():
		var id: String = Game.inventory[index]
		_item_details(id)
		var row := _action_row()
		_action(row, "Verkaufen (%d Gold)" % Game.sell_price(id), func(): return Game.sell_item(index))


func _render_log() -> void:
	var fresh := _count_new_log()
	if fresh > 0:
		_label("Neu seit deinem letzten Blick:", 30, GOLD_COLOR)
	if Game.log_entries.is_empty():
		_label("Noch nichts passiert.")
	for i in range(Game.log_entries.size()):
		var e: Dictionary = Game.log_entries[i]
		var color := TEXT_COLOR if i < fresh else Color(1, 1, 1, 0.6)
		_label("%s   %s" % [Game.format_time(float(e["t"])), e["text"]], 26, color)


func _render_test() -> void:
	_label("Hier kannst du Ereignisse sofort auslösen.", 24, Color(1, 1, 1, 0.7))
	var actions := [
		["Goblin-Kampf", _t_goblin], ["Boss-Kampf", _t_boss],
		["Gebiet wechseln", _t_area], ["Händler rufen", _t_merchant],
		["Item finden", _t_item], ["+50 Gold", _t_gold],
		["1 Std vorspulen", _t_skip1], ["8 Std vorspulen", _t_skip8],
		["Alles auffüllen", _t_restore], ["Benachrichtigungen erlauben", _t_notify],
		["Boss-Warnung", _t_warning], ["Spielstand löschen", _t_reset],
	]
	for i in range(0, actions.size(), 2):
		var row := _action_row()
		for a in actions.slice(i, i + 2):
			_action(row, a[0], a[1])
	_label("Benachrichtigungen: %s" % _notify_status(), 22, Color(1, 1, 1, 0.6))
	_label(Game.next_boss_hint(), 22, Color(1, 1, 1, 0.6))
	if Game.time_offset > 0.0:
		_label("Testuhr: %s (+%d Std vorgespult)" % [Game.format_time(Game.now()), int(Game.time_offset / 3600.0)], 22, Color(1, 1, 1, 0.6))


func _t_goblin() -> String:
	_close_panel()
	Game.debug_fight("goblin")
	return ""


func _t_boss() -> String:
	_close_panel()
	Game.debug_fight("boss")
	return ""


func _t_warning() -> String:
	_close_panel()
	Game.debug_boss_warning()
	return ""


func _t_area() -> String:
	_close_panel()
	Game.debug_area()
	return ""


func _t_merchant() -> String:
	_close_panel()
	Game.debug_merchant()
	return ""


func _t_item() -> String:
	_close_panel()
	Game.debug_item()
	return ""


func _t_gold() -> String:
	Game.give_gold(50)
	return "+50 Gold"


func _t_skip1() -> String:
	_skip(3600)
	return ""


func _t_skip8() -> String:
	_skip(8 * 3600)
	return ""


func _t_restore() -> String:
	Game.full_restore()
	return "Alles aufgefüllt."


func _t_notify() -> String:
	Notifier.request_permission()
	return ""


func _t_reset() -> String:
	_close_panel()
	Game.reset()
	return "Ein neuer Ritter erwacht."


func _skip(seconds: float) -> void:
	Game.debug_skip(seconds)
	if Game.count_new_log() > 0:
		_open_panel("log")
	else:
		_close_panel()
		_say("Es ist nichts passiert.")


func _notify_status() -> String:
	match Notifier.permission():
		"granted":
			return "erlaubt (kommen, wenn das Spiel im Hintergrund offen ist)"
		"denied":
			return "blockiert (in den Browser-Einstellungen änderbar)"
		"unsupported":
			return "hier nicht möglich"
	return "noch nicht erlaubt"
