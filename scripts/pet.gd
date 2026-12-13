extends Control
## Die Bühne: der wiedererweckte Ritter, Gegner bei Kämpfen und der Händler.
## Alles wird aus den Sprite-Sheets gezeichnet.

signal tapped
signal merchant_tapped
signal fight_finished(result: Dictionary)

const SHEET := preload("res://assets/characters/knight.png")
## Größe einer Zelle im Sheet (alle Bilder stehen mit den Füßen unten, mittig).
const CELL := Vector2(274, 155)
const ART_HEIGHT := 128.0
## Zeile im Sheet, Anzahl Bilder, Bilder pro Sekunde, Endlosschleife?
const ANIMS := {
	"idle": {"row": 0, "frames": 4, "fps": 5.0, "loop": true},
	"walk": {"row": 1, "frames": 8, "fps": 10.0, "loop": true},
	"run": {"row": 2, "frames": 7, "fps": 12.0, "loop": true},
	"run_attack": {"row": 3, "frames": 6, "fps": 12.0, "loop": false},
	"attack1": {"row": 4, "frames": 5, "fps": 10.0, "loop": false},
	"attack2": {"row": 5, "frames": 4, "fps": 9.0, "loop": false},
}
const KNIGHT_ATTACKS := ["attack1", "attack2", "run_attack"]
const WALK_SPEED := 0.12   # Anteil der Breite pro Sekunde
const MERCHANT_X := 0.84

var condition := "ok"
var show_merchant := false

var _anim := "idle"
var _frame_time := 0.0
var _queue: Array[String] = []
var _x := 0.5
var _target_x := 0.5
var _facing := 1.0
var _wander_timer := 3.0
var _time := 0.0
var _bounce := 0.0
var _knight_shake := 0.0
var _fallen := 0.0          # 0 = steht, 1 = liegt (tot)

# Kampf
var _fight: Dictionary = {}
var _steps: Array = []
var _step_time := 0.0
var _enemy_tex: Texture2D
var _enemy: Dictionary = {}
var _enemy_anim: Dictionary = {}
var _enemy_loop := true
var _enemy_frame_time := 0.0
var _enemy_x := 1.2
var _enemy_target_x := 0.7
var _enemy_alpha := 1.0
var _enemy_shake := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func is_fighting() -> bool:
	return not _fight.is_empty()


## Spielt einmalige Animationen ab, danach geht es normal weiter.
func perform(names: Array[String]) -> void:
	if is_fighting():
		return
	_queue = names.duplicate()
	_start(_queue.pop_front())


func bounce() -> void:
	_bounce = 1.0


func _start(anim_name: String) -> void:
	_anim = anim_name
	_frame_time = 0.0


# --- Kampf abspielen --------------------------------------------------------

func play_fight(result: Dictionary) -> void:
	_fight = result
	_enemy = Enemies.get_enemy(result["enemy"])
	_enemy_tex = load(_enemy["sheet"])
	_enemy_alpha = 1.0
	_enemy_x = 1.25
	_enemy_target_x = 0.70
	_target_x = 0.30
	_queue.clear()
	_set_enemy_anim(_enemy["anims"]["enter"], true)
	_facing = 1.0 if _target_x >= _x else -1.0
	_start("run" if absf(_x - _target_x) > 0.03 else "idle")

	# Ablauf: reinkommen, ein paar Schlagabtausche, Ende
	_steps = [{"time": 1.0, "do": "enter"}]
	var exchanges := clampi(int(result["rounds"]), 1, 4)
	for i in range(exchanges):
		_steps.append({"time": 0.7, "do": "knight_attack"})
		var last := i == exchanges - 1
		if not (last and result["won"]):
			_steps.append({"time": 0.8, "do": "enemy_attack"})
	_steps.append({"time": 1.6, "do": "win" if result["won"] else "lose"})
	_step_time = 0.0
	_begin_step()


func _set_enemy_anim(anim: Dictionary, loop: bool) -> void:
	_enemy_anim = anim
	_enemy_loop = loop
	_enemy_frame_time = 0.0


func _begin_step() -> void:
	if _steps.is_empty():
		var result := _fight
		_fight = {}
		_enemy = {}
		_facing = 1.0
		if condition != "dead":
			_start("idle")
		fight_finished.emit(result)
		return
	var step: Dictionary = _steps[0]
	match step["do"]:
		"knight_attack":
			_facing = 1.0
			_start(KNIGHT_ATTACKS[randi() % KNIGHT_ATTACKS.size()])
			_enemy_shake = 0.35
			_set_enemy_anim(_enemy["anims"]["idle"], true)
		"enemy_attack":
			var list: Array = _enemy["anims"]["attack"]
			_set_enemy_anim(list[randi() % list.size()], false)
			_knight_shake = 0.35
		"win":
			_start("idle")
			if _enemy["anims"].has("death"):
				_set_enemy_anim(_enemy["anims"]["death"], false)
			else:
				_set_enemy_anim(_enemy["anims"]["enter"], true)
				_enemy_target_x = 1.4   # Goblin flieht
		"lose":
			_set_enemy_anim(_enemy["anims"]["idle"], true)


func _update_fight(delta: float) -> void:
	_step_time += delta
	var step: Dictionary = _steps[0]
	var action: String = step["do"]
	# Ritter läuft auf seine Position
	if _anim == "run":
		_x = move_toward(_x, _target_x, delta * 0.5)
		if is_equal_approx(_x, _target_x):
			_start("idle")
	_enemy_x = move_toward(_enemy_x, _enemy_target_x, delta * 0.6)
	if action == "enter" and is_equal_approx(_enemy_x, _enemy_target_x) and _enemy_anim != _enemy["anims"]["idle"]:
		_set_enemy_anim(_enemy["anims"]["idle"], true)
	if action == "win":
		var has_death: bool = _enemy["anims"].has("death")
		if not has_death or _step_time > 1.0:
			_enemy_alpha = maxf(0.0, _enemy_alpha - delta * (1.5 if has_death else 0.8))
	if _step_time >= float(step["time"]):
		_steps.pop_front()
		_step_time = 0.0
		_begin_step()


# --- Ablauf -----------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_bounce = maxf(0.0, _bounce - delta * 2.5)
	_knight_shake = maxf(0.0, _knight_shake - delta)
	_enemy_shake = maxf(0.0, _enemy_shake - delta)
	var lying := condition == "dead" and not is_fighting()
	_fallen = move_toward(_fallen, 1.0 if lying else 0.0, delta * 2.0)

	var info: Dictionary = ANIMS[_anim]
	var speed := 0.5 if condition == "sad" else 1.0
	_frame_time += delta * info["fps"] * speed
	if not _enemy.is_empty():
		_enemy_frame_time += delta * float(_enemy_anim["fps"])

	if not info["loop"] and _frame_time >= info["frames"]:
		if _queue.is_empty():
			_start("idle")
		else:
			_start(_queue.pop_front())

	if is_fighting():
		_update_fight(delta)
	elif _anim == "walk":
		_x = move_toward(_x, _target_x, WALK_SPEED * delta * speed)
		if is_equal_approx(_x, _target_x):
			_start("idle")
	elif _anim == "idle" and condition != "sleeping" and condition != "dead":
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(3.0, 8.0)
			_target_x = randf_range(0.2, 0.62 if show_merchant else 0.75)
			if absf(_target_x - _x) > 0.05:
				_facing = signf(_target_x - _x)
				_start("walk")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var on_merchant := absf(event.position.x - size.x * MERCHANT_X) < size.x * 0.12
		if show_merchant and not is_fighting() and on_merchant:
			merchant_tapped.emit()
		else:
			tapped.emit()


# --- Zeichnen ---------------------------------------------------------------

func _knight_scale() -> float:
	return maxf(1.0, floorf(size.y * 0.5 / CELL.y * 2.0) / 2.0)


func _draw() -> void:
	var ks := _knight_scale()
	var ground := size.y * 0.84

	if show_merchant and not is_fighting():
		_draw_merchant(Vector2(size.x * MERCHANT_X, ground), ART_HEIGHT * ks * 0.95)

	# Gegner
	if not _enemy.is_empty() and _enemy_alpha > 0.0:
		var es := ks * ART_HEIGHT * float(_enemy["size"]) / float(_enemy["art_height"])
		var cell: Vector2 = _enemy["cell"]
		var count: int = _enemy_anim["frames"]
		var f := int(_enemy_frame_time)
		f = f % count if _enemy_loop else mini(f, count - 1)
		var flip := -1.0 if _enemy["faces_right"] else 1.0   # Gegner schauen nach links
		var shake := sin(_time * 60.0) * 8.0 * _enemy_shake
		var feet := Vector2(size.x * _enemy_x + shake, ground)
		_draw_shadow(Vector2(size.x * _enemy_x, ground), cell.y * es * 0.3)
		_draw_frame(_enemy_tex, cell, int(_enemy_anim["row"]), f, feet, es, flip, Color(1, 1, 1, _enemy_alpha))

	# Ritter
	var info: Dictionary = ANIMS[_anim]
	var frame := int(_frame_time) % int(info["frames"])
	if condition == "sleeping" or condition == "dead":
		frame = 0
	var shake_k := sin(_time * 60.0) * 8.0 * _knight_shake
	var feet_k := Vector2(size.x * _x + shake_k, ground - sin(_bounce * PI) * 40.0)
	var tint := Color.WHITE
	match condition:
		"sad":
			tint = Color(0.75, 0.75, 0.85)
		"sleeping":
			tint = Color(0.55, 0.6, 0.8)
		"dead":
			tint = Color(0.45, 0.45, 0.5, 0.85)
	_draw_shadow(Vector2(size.x * _x, ground), CELL.y * ks * 0.3)
	# Tot: liegt auf dem Boden (um die Füße gedreht und etwas angehoben)
	feet_k += Vector2(ART_HEIGHT * ks * 0.45, -22.0 * ks) * _fallen
	_draw_frame(SHEET, CELL, int(info["row"]), frame, feet_k, ks, _facing, tint, -_fallen * PI * 0.5)

	if condition == "sleeping":
		var font := ThemeDB.fallback_font
		var head := feet_k + Vector2(0, -ART_HEIGHT * ks * 0.85)
		for i in range(3):
			var t := fmod(_time * 0.5 + i / 3.0, 1.0)
			var pos := head + Vector2(40 + t * 60, -t * 110)
			draw_string(font, pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 + t * 30), Color(1, 1, 1, 1.0 - t))


func _draw_frame(tex: Texture2D, cell: Vector2, row: int, frame: int, feet: Vector2, scale_f: float,
		flip: float, tint: Color, rotation_rad := 0.0) -> void:
	var region := Rect2(Vector2(frame * cell.x, row * cell.y), cell)
	var draw_size := cell * scale_f
	draw_set_transform(feet, rotation_rad, Vector2(flip, 1.0))
	draw_texture_rect_region(tex, Rect2(Vector2(-draw_size.x / 2.0, -draw_size.y), draw_size), region, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_shadow(feet: Vector2, radius: float) -> void:
	draw_set_transform(feet, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Platzhalter-Händler: Kapuzengestalt mit Laterne und Rucksack.
func _draw_merchant(feet: Vector2, h: float) -> void:
	var w := h * 0.42
	var sway := sin(_time * 1.5) * h * 0.01
	_draw_shadow(feet, w * 0.7)
	# Rucksack
	draw_rect(Rect2(feet + Vector2(w * 0.15, -h * 0.85), Vector2(w * 0.55, h * 0.5)), Color(0.35, 0.22, 0.12))
	draw_rect(Rect2(feet + Vector2(w * 0.15, -h * 0.85), Vector2(w * 0.55, h * 0.08)), Color(0.25, 0.15, 0.08))
	# Mantel
	var cloak := PackedVector2Array([
		feet + Vector2(-w * 0.55, 0), feet + Vector2(w * 0.5, 0),
		feet + Vector2(w * 0.3 + sway, -h * 0.7), feet + Vector2(w * 0.05 + sway, -h * 0.98),
		feet + Vector2(-w * 0.3 + sway, -h * 0.72),
	])
	draw_colored_polygon(cloak, Color(0.22, 0.18, 0.25))
	# Kapuze, Gesicht im Schatten, leuchtende Augen
	draw_circle(feet + Vector2(sway, -h * 0.78), w * 0.28, Color(0.28, 0.22, 0.3))
	draw_circle(feet + Vector2(-w * 0.06 + sway, -h * 0.76), w * 0.17, Color(0.05, 0.04, 0.06))
	draw_circle(feet + Vector2(-w * 0.12 + sway, -h * 0.77), w * 0.03, Color(1.0, 0.85, 0.4))
	draw_circle(feet + Vector2(sway, -h * 0.77), w * 0.03, Color(1.0, 0.85, 0.4))
	# Laterne
	var lantern := feet + Vector2(-w * 0.7, -h * 0.42 + sin(_time * 2.0) * 4.0)
	draw_line(lantern + Vector2(0, -h * 0.08), feet + Vector2(-w * 0.35, -h * 0.55), Color(0.2, 0.15, 0.1), 4.0)
	for i in range(4):
		draw_circle(lantern, w * (0.45 - i * 0.1), Color(1.0, 0.8, 0.3, 0.07))
	draw_circle(lantern, w * 0.1, Color(1.0, 0.9, 0.5))
	# Schild "Händler"
	var font := ThemeDB.fallback_font
	var label_pos := feet + Vector2(-w * 1.0, -h * 1.05)
	draw_string_outline(font, label_pos, "Händler", HORIZONTAL_ALIGNMENT_CENTER, w * 2.0, 28, 6, Color(0, 0, 0, 0.8))
	draw_string(font, label_pos, "Händler", HORIZONTAL_ALIGNMENT_CENTER, w * 2.0, 28, Color(1.0, 0.9, 0.6))
