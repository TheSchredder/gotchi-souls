extends Control
## Hauptbildschirm: Werte oben, Ritter in der Mitte, Knöpfe unten.
## Die Oberfläche wird hier im Code gebaut, damit alles an einer Stelle steht.

const PetView := preload("res://scripts/pet.gd")

const BG_DAY := Color(0.11, 0.08, 0.18)
const BG_NIGHT := Color(0.04, 0.03, 0.08)
const TEXT_COLOR := Color(0.95, 0.93, 1.0)
const BAR_COLORS := {
	"hunger": Color(1.0, 0.70, 0.35),
	"mood": Color(1.0, 0.50, 0.70),
	"energy": Color(0.45, 0.85, 1.0),
}

var _bg: TextureRect
var _shade: ColorRect
var _title: Label
var _age: Label
var _area_label: Label
var _bars := {}
var _bar_values := {}
var _pet: PetView
var _bubble: Label
var _bubble_tween: Tween
var _btn_feed: Button
var _btn_play: Button
var _btn_sleep: Button


func _ready() -> void:
	theme = _make_theme()
	_build_ui()
	if Game.welcome_message != "":
		_say(Game.welcome_message)
	_refresh()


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
	_bg.texture = Areas.texture(Game.area)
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
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 24)
	margin.add_child(root)

	# Kopfzeile
	_title = Label.new()
	_title.text = Game.pet_name
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 52)
	root.add_child(_title)

	_age = Label.new()
	_age.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_age.add_theme_font_size_override("font_size", 26)
	_age.modulate = Color(1, 1, 1, 0.75)
	root.add_child(_age)

	_area_label = Label.new()
	_area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_area_label.add_theme_font_size_override("font_size", 30)
	root.add_child(_area_label)

	# Werte
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 14)
	root.add_child(stats)
	_add_stat(stats, "hunger", "Sattheit")
	_add_stat(stats, "mood", "Laune")
	_add_stat(stats, "energy", "Energie")

	# Ritter + Sprechblase
	var pet_area := Control.new()
	pet_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(pet_area)

	_pet = PetView.new()
	_pet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pet.tapped.connect(func(): _act(Game.pet()))
	pet_area.add_child(_pet)

	_bubble = Label.new()
	_bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bubble.offset_bottom = 70
	_bubble.add_theme_font_size_override("font_size", 36)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.modulate.a = 0.0
	pet_area.add_child(_bubble)

	# Knöpfe
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 18)
	root.add_child(buttons)
	_btn_feed = _add_button(buttons, "Füttern", func(): _act(Game.feed()))
	_btn_play = _add_button(buttons, "Trainieren", _on_play)
	_btn_sleep = _add_button(buttons, "Schlafen", func(): _act(Game.toggle_sleep()))


func _add_stat(parent: Control, key: String, label_text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 170
	row.add_child(label)

	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.show_percentage = false
	bar.custom_minimum_size.y = 34
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	bg.set_corner_radius_all(17)
	var fill := StyleBoxFlat.new()
	fill.bg_color = BAR_COLORS[key]
	fill.set_corner_radius_all(17)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)

	var value := Label.new()
	value.custom_minimum_size.x = 70
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)

	_bars[key] = bar
	_bar_values[key] = value


func _add_button(parent: Control, text: String, on_press: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = 140
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(on_press)
	parent.add_child(btn)
	return btn


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 32
	t.set_color("font_color", "Label", TEXT_COLOR)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 8)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(28)
		match state:
			"normal":
				sb.bg_color = Color(0.30, 0.22, 0.48)
			"hover":
				sb.bg_color = Color(0.36, 0.27, 0.56)
			"pressed":
				sb.bg_color = Color(0.48, 0.38, 0.72)
			"disabled":
				sb.bg_color = Color(0.20, 0.16, 0.30)
		t.set_stylebox(state, "Button", sb)
	t.set_color("font_color", "Button", TEXT_COLOR)
	t.set_color("font_hover_color", "Button", TEXT_COLOR)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	t.set_font_size("font_size", "Button", 34)
	return t


# --- Laufzeit ---------------------------------------------------------------

func _refresh() -> void:
	var values := {"hunger": Game.hunger, "mood": Game.mood, "energy": Game.energy}
	for key in values:
		_bars[key].value = values[key]
		_bar_values[key].text = str(int(ceil(values[key])))
	_age.text = "Alter: " + Game.get_age_text()
	_pet.condition = Game.get_condition()
	_btn_feed.disabled = Game.sleeping
	_btn_play.disabled = Game.sleeping
	_btn_sleep.text = "Aufwecken" if Game.sleeping else "Schlafen"
	_area_label.text = "Ort: " + Areas.display_name(Game.area)
	_shade.color.a = lerpf(_shade.color.a, 0.7 if Game.sleeping else 0.35, 0.08)


func _on_play() -> void:
	var mood_before := Game.mood
	var message := Game.play()
	if Game.mood > mood_before:
		_pet.perform(["attack1", "attack2"] as Array[String])
		_say(message)
	else:
		_act(message)


func _act(message: String) -> void:
	_pet.bounce()
	_say(message)


func _say(message: String) -> void:
	_bubble.text = message
	if _bubble_tween:
		_bubble_tween.kill()
	_bubble.modulate.a = 1.0
	_bubble_tween = create_tween()
	_bubble_tween.tween_interval(1.8)
	_bubble_tween.tween_property(_bubble, "modulate:a", 0.0, 0.6)
