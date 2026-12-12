extends Control
## Platzhalter-Grafik der Seele: ein kleiner Geist, mit Code gezeichnet.
## Wird später durch echte Sprites/Assets ersetzt.

signal tapped

const COLOR_HAPPY := Color(0.62, 0.94, 0.94)
const COLOR_OK := Color(0.70, 0.82, 0.96)
const COLOR_SAD := Color(0.62, 0.64, 0.78)
const COLOR_SLEEP := Color(0.55, 0.60, 0.85)
const COLOR_FACE := Color(0.11, 0.08, 0.18)
const COLOR_BLUSH := Color(1.0, 0.55, 0.65, 0.55)

var condition := "ok"
var _time := 0.0
var _bounce := 0.0   # kurzer Hüpfer nach Aktionen


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	_time += delta
	_bounce = maxf(0.0, _bounce - delta * 2.5)
	queue_redraw()


func bounce() -> void:
	_bounce = 1.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		bounce()
		tapped.emit()
		accept_event()


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.32
	var speed := 1.0 if condition == "sleeping" else 2.2
	var bob := sin(_time * speed) * r * 0.06
	var hop := -sin(_bounce * PI) * r * 0.35
	var c := Vector2(size.x * 0.5, size.y * 0.45 + bob + hop)

	# Schatten
	var shadow_scale := 1.0 - (bob + hop) / (r * 2.0)
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.45 + r * 1.35), 0.0, Vector2(1.0, 0.25) * shadow_scale)
	draw_circle(Vector2.ZERO, r * 0.8, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Leuchten
	var body_color := _body_color()
	for i in range(3):
		var glow := body_color
		glow.a = 0.06
		draw_circle(c, r * (1.25 + i * 0.12), glow)

	draw_colored_polygon(_ghost_shape(c, r), body_color)
	_draw_face(c, r)

	if condition == "sleeping":
		var font := ThemeDB.fallback_font
		for i in range(3):
			var t := fmod(_time * 0.5 + i / 3.0, 1.0)
			var pos := c + Vector2(r * 0.8 + t * r * 0.5, -r * 0.9 - t * r * 0.9)
			var col := Color(1, 1, 1, 1.0 - t)
			draw_string(font, pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * (0.3 + t * 0.3)), col)


func _body_color() -> Color:
	match condition:
		"happy":
			return COLOR_HAPPY
		"sad":
			return COLOR_SAD
		"sleeping":
			return COLOR_SLEEP
	return COLOR_OK


func _ghost_shape(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	# Runder Kopf (von links über oben nach rechts)
	for i in range(25):
		var a := PI + PI * i / 24.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	# Rechte Seite runter
	pts.append(c + Vector2(r, r * 0.95))
	# Welliger Saum von rechts nach links
	var steps := 36
	for i in range(1, steps):
		var t := float(i) / steps
		var x := r - 2.0 * r * t
		var y := r * 1.05 + sin(t * TAU * 2.0 + _time * 3.0) * r * 0.12
		pts.append(c + Vector2(x, y))
	pts.append(c + Vector2(-r, r * 0.95))
	return pts


func _draw_face(c: Vector2, r: float) -> void:
	var eye_dx := r * 0.36
	var eye_y := c.y - r * 0.05
	var left := Vector2(c.x - eye_dx, eye_y)
	var right := Vector2(c.x + eye_dx, eye_y)
	var w := maxf(3.0, r * 0.07)

	# Blinzeln alle paar Sekunden
	var blinking := fmod(_time, 3.7) < 0.12

	match condition:
		"sleeping":
			for p in [left, right]:
				draw_arc(p, r * 0.13, 0.15 * PI, 0.85 * PI, 12, COLOR_FACE, w, true)
			draw_circle(Vector2(c.x, c.y + r * 0.35), r * 0.07, COLOR_FACE)
		"happy":
			for p in [left, right]:
				if blinking:
					draw_line(p - Vector2(r * 0.12, 0), p + Vector2(r * 0.12, 0), COLOR_FACE, w, true)
				else:
					draw_arc(p + Vector2(0, r * 0.06), r * 0.14, 1.15 * PI, 1.85 * PI, 12, COLOR_FACE, w, true)
			draw_arc(Vector2(c.x, c.y + r * 0.22), r * 0.18, 0.1 * PI, 0.9 * PI, 16, COLOR_FACE, w, true)
			draw_circle(left + Vector2(-r * 0.08, r * 0.25), r * 0.1, COLOR_BLUSH)
			draw_circle(right + Vector2(r * 0.08, r * 0.25), r * 0.1, COLOR_BLUSH)
		"sad":
			for p in [left, right]:
				if blinking:
					draw_line(p - Vector2(r * 0.1, 0), p + Vector2(r * 0.1, 0), COLOR_FACE, w, true)
				else:
					draw_circle(p, r * 0.1, COLOR_FACE)
			draw_line(left + Vector2(-r * 0.12, -r * 0.22), left + Vector2(r * 0.1, -r * 0.3), COLOR_FACE, w, true)
			draw_line(right + Vector2(r * 0.12, -r * 0.22), right + Vector2(-r * 0.1, -r * 0.3), COLOR_FACE, w, true)
			draw_arc(Vector2(c.x, c.y + r * 0.48), r * 0.16, 1.15 * PI, 1.85 * PI, 16, COLOR_FACE, w, true)
			# Träne
			var tear_t := fmod(_time * 0.6, 1.0)
			draw_circle(left + Vector2(0, r * 0.15 + tear_t * r * 0.4), r * 0.05, Color(0.5, 0.8, 1.0, 1.0 - tear_t))
		_:
			for p in [left, right]:
				if blinking:
					draw_line(p - Vector2(r * 0.1, 0), p + Vector2(r * 0.1, 0), COLOR_FACE, w, true)
				else:
					draw_circle(p, r * 0.1, COLOR_FACE)
					draw_circle(p + Vector2(-r * 0.03, -r * 0.04), r * 0.035, Color.WHITE)
			draw_line(Vector2(c.x - r * 0.12, c.y + r * 0.3), Vector2(c.x + r * 0.12, c.y + r * 0.3), COLOR_FACE, w, true)
