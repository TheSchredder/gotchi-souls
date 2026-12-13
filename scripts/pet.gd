extends Control
## Die Spielfigur: der wiedererweckte Ritter, aus dem Sprite-Sheet animiert.
## Er wandert in seinem Gebiet hin und her und reagiert auf Aktionen.

signal tapped

const SHEET := preload("res://assets/characters/knight.png")
## Größe einer Zelle im Sheet (alle Bilder stehen mit den Füßen unten, mittig).
const CELL := Vector2(274, 155)
## Zeile im Sheet, Anzahl Bilder, Bilder pro Sekunde, Endlosschleife?
const ANIMS := {
	"idle": {"row": 0, "frames": 4, "fps": 5.0, "loop": true},
	"walk": {"row": 1, "frames": 8, "fps": 10.0, "loop": true},
	"run": {"row": 2, "frames": 7, "fps": 12.0, "loop": true},
	"run_attack": {"row": 3, "frames": 6, "fps": 12.0, "loop": false},
	"attack1": {"row": 4, "frames": 5, "fps": 9.0, "loop": false},
	"attack2": {"row": 5, "frames": 4, "fps": 8.0, "loop": false},
}
const WALK_SPEED := 0.12   # Anteil der Breite pro Sekunde

var condition := "ok"

var _anim := "idle"
var _frame_time := 0.0
var _queue: Array[String] = []   # einmalige Animationen, die nacheinander laufen
var _x := 0.5                    # Position 0..1 über die Breite
var _target_x := 0.5
var _facing := 1.0
var _wander_timer := 3.0
var _time := 0.0
var _bounce := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Spielt einmalige Animationen ab, danach geht es normal weiter.
func perform(names: Array[String]) -> void:
	_queue = names.duplicate()
	_start(_queue.pop_front())


func bounce() -> void:
	_bounce = 1.0


func _start(anim_name: String) -> void:
	_anim = anim_name
	_frame_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	_bounce = maxf(0.0, _bounce - delta * 2.5)
	var info: Dictionary = ANIMS[_anim]
	var speed := 0.5 if condition == "sad" else 1.0
	_frame_time += delta * info["fps"] * speed

	if not info["loop"] and _frame_time >= info["frames"]:
		if _queue.is_empty():
			_start("idle")
		else:
			_start(_queue.pop_front())
	elif _anim == "walk":
		var step := WALK_SPEED * delta * speed
		_x = move_toward(_x, _target_x, step)
		if is_equal_approx(_x, _target_x):
			_start("idle")
	elif _anim == "idle" and condition != "sleeping":
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(3.0, 8.0)
			_target_x = randf_range(0.25, 0.75)
			if absf(_target_x - _x) > 0.05:
				_facing = signf(_target_x - _x)
				_start("walk")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()
		accept_event()


func _draw() -> void:
	var info: Dictionary = ANIMS[_anim]
	var frame := int(_frame_time) % int(info["frames"])
	if condition == "sleeping":
		frame = 0
	var region := Rect2(Vector2(frame * CELL.x, info["row"] * CELL.y), CELL)

	var scale_factor := floorf(size.y * 0.55 / CELL.y * 2.0) / 2.0
	scale_factor = maxf(scale_factor, 1.0)
	var draw_size := CELL * scale_factor
	var feet := Vector2(size.x * _x, size.y * 0.82 - sin(_bounce * PI) * 40.0)

	# Schatten
	draw_set_transform(feet, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, draw_size.y * 0.22, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var tint := Color.WHITE
	match condition:
		"sad":
			tint = Color(0.75, 0.75, 0.85)
		"sleeping":
			tint = Color(0.55, 0.6, 0.8)

	# Spiegeln, wenn er nach links schaut
	draw_set_transform(feet, 0.0, Vector2(_facing, 1.0))
	var rect := Rect2(Vector2(-draw_size.x / 2.0, -draw_size.y), draw_size)
	draw_texture_rect_region(SHEET, rect, region, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if condition == "sleeping":
		var font := ThemeDB.fallback_font
		var head := feet + Vector2(0, -draw_size.y * 0.8)
		for i in range(3):
			var t := fmod(_time * 0.5 + i / 3.0, 1.0)
			var pos := head + Vector2(40 + t * 60, -t * 110)
			draw_string(font, pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 + t * 30), Color(1, 1, 1, 1.0 - t))
