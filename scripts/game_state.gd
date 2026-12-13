extends Node
## Spielstand des Ritters: Werte, Zeitablauf und Speichern.
## Als Autoload "Game" überall erreichbar.

const SAVE_PATH := "user://save.json"
const MAX_VALUE := 100.0

# Wie viele Punkte pro Minute verloren gehen (wach).
const HUNGER_DECAY := 1.2   # satt -> hungrig in ca. 80 Minuten
const MOOD_DECAY := 0.9
const ENERGY_DECAY := 0.7
# Im Schlaf
const SLEEP_ENERGY_GAIN := 6.0
const SLEEP_HUNGER_FACTOR := 0.5
const SLEEP_MOOD_FACTOR := 0.3
# Höchstens so viel Zeit wird nachgerechnet, wenn das Spiel zu war.
const MAX_OFFLINE_SECONDS := 12 * 60 * 60
const AUTOSAVE_SECONDS := 5.0

var pet_name := "Ritter"
var hunger := 80.0   # 100 = satt, 0 = am Verhungern
var mood := 80.0
var energy := 80.0
var sleeping := false
var area := ""
var born_at := 0.0
var last_update := 0.0
## Text, der beim Start einmal angezeigt wird (z.B. was in der Abwesenheit passiert ist).
var welcome_message := ""

var _save_timer := 0.0


func _ready() -> void:
	load_game()


func _process(delta: float) -> void:
	simulate(delta)
	last_update = _now()
	_save_timer += delta
	if _save_timer >= AUTOSAVE_SECONDS:
		_save_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, \
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			save_game()


# --- Zeitablauf -------------------------------------------------------------

func simulate(seconds: float) -> void:
	var minutes := seconds / 60.0
	if sleeping:
		energy += SLEEP_ENERGY_GAIN * minutes
		hunger -= HUNGER_DECAY * SLEEP_HUNGER_FACTOR * minutes
		mood -= MOOD_DECAY * SLEEP_MOOD_FACTOR * minutes
		if energy >= MAX_VALUE:
			sleeping = false   # ausgeschlafen, wacht von selbst auf
	else:
		hunger -= HUNGER_DECAY * minutes
		energy -= ENERGY_DECAY * minutes
		var mood_factor := 1.0
		if hunger < 25.0:
			mood_factor += 1.0   # Hunger macht schlechte Laune
		if energy < 15.0:
			mood_factor += 0.5
		mood -= MOOD_DECAY * mood_factor * minutes
	_clamp_values()


func _simulate_offline(seconds: float) -> void:
	seconds = clampf(seconds, 0.0, MAX_OFFLINE_SECONDS)
	# In Minutenschritten, damit z.B. das Aufwachen korrekt passiert.
	while seconds > 0.0:
		var step := minf(60.0, seconds)
		simulate(step)
		seconds -= step


func _clamp_values() -> void:
	hunger = clampf(hunger, 0.0, MAX_VALUE)
	mood = clampf(mood, 0.0, MAX_VALUE)
	energy = clampf(energy, 0.0, MAX_VALUE)


# --- Aktionen (geben einen kurzen Text für die Sprechblase zurück) ----------

func feed() -> String:
	if sleeping:
		return "Pssst... es schläft."
	if hunger > 92.0:
		mood -= 5.0
		_clamp_values()
		save_game()
		return "Bin schon pappsatt!"
	hunger += 25.0
	mood += 3.0
	_clamp_values()
	save_game()
	return "Mmmh, lecker!"


func play() -> String:
	if sleeping:
		return "Pssst... es schläft."
	if energy < 10.0:
		return "Zu müde zum Trainieren..."
	if hunger < 10.0:
		return "Ich hab zu viel Hunger!"
	mood += 20.0
	energy -= 10.0
	hunger -= 5.0
	_clamp_values()
	save_game()
	return "Für dich, mein Gott!"


func toggle_sleep() -> String:
	sleeping = not sleeping
	save_game()
	return "Gute Nacht..." if sleeping else "Guten Morgen!"


func pet() -> String:
	if sleeping:
		return "Zzz..."
	mood += 2.0
	_clamp_values()
	return "...danke."


func reset() -> void:
	hunger = 80.0
	mood = 80.0
	energy = 80.0
	sleeping = false
	area = Areas.random_id()
	born_at = _now()
	last_update = born_at
	save_game()


# --- Abfragen ---------------------------------------------------------------

## "sleeping", "sad", "happy" oder "ok"
func get_condition() -> String:
	if sleeping:
		return "sleeping"
	if minf(hunger, minf(mood, energy)) < 25.0:
		return "sad"
	if (hunger + mood + energy) / 3.0 > 70.0:
		return "happy"
	return "ok"


func get_age_text() -> String:
	var seconds := int(_now() - born_at)
	var days := seconds / 86400
	var hours := (seconds % 86400) / 3600
	var minutes := (seconds % 3600) / 60
	if days > 0:
		return "%d T %d Std" % [days, hours]
	if hours > 0:
		return "%d Std %d Min" % [hours, minutes]
	return "%d Min" % minutes


# --- Speichern & Laden ------------------------------------------------------

func save_game() -> void:
	last_update = _now()
	var data := {
		"version": 1,
		"pet_name": pet_name,
		"hunger": hunger,
		"mood": mood,
		"energy": energy,
		"sleeping": sleeping,
		"area": area,
		"born_at": born_at,
		"last_update": last_update,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		reset()
		welcome_message = "Wer... hat mich geweckt?"
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text()) if file else null
	if typeof(data) != TYPE_DICTIONARY:
		reset()
		return
	pet_name = str(data.get("pet_name", pet_name))
	hunger = float(data.get("hunger", hunger))
	mood = float(data.get("mood", mood))
	energy = float(data.get("energy", energy))
	sleeping = bool(data.get("sleeping", false))
	area = str(data.get("area", ""))
	born_at = float(data.get("born_at", _now()))
	last_update = float(data.get("last_update", _now()))
	var away := _now() - last_update
	_simulate_offline(away)
	last_update = _now()
	if away > 60.0 * 30.0:
		welcome_message = "Da bist du ja wieder!"
	else:
		welcome_message = "Hallo!"
	# Manchmal ist der Ritter weitergezogen, während das Spiel zu war.
	if not Areas.LIST.has(area):
		area = Areas.random_id()
	elif randf() < Areas.CHANGE_CHANCE:
		area = Areas.random_id(area)
		welcome_message = "Ich bin weitergezogen..."
	save_game()


func _now() -> float:
	return Time.get_unix_time_from_system()
