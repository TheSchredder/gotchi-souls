extends Node
## Spielstand und Welt-Simulation des Ritters.
## Als Autoload "Game" überall erreichbar.
##
## Die Welt läuft weiter, auch wenn das Spiel zu ist: Beim Öffnen wird die
## verpasste Zeit Minute für Minute nachgerechnet (Werte, Kämpfe, Funde,
## Gebietswechsel, Boss um 21 Uhr). Was passiert, landet im Tagebuch.

## Ein Ereignis ist passiert (live = vor den Augen des Spielers, z.B. ein Kampf).
signal event_happened(event: Dictionary)
signal state_changed

const SAVE_PATH := "user://save.json"
const MAX_VALUE := 100.0
const INVENTORY_SIZE := 4
const LOG_SIZE := 40

# Wie viele Punkte pro Minute verloren gehen (wach). Ausgelegt auf
# "ein paar Mal am Tag reinschauen": satt -> hungrig in ca. 10 Stunden.
const HUNGER_DECAY := 0.17
const MOOD_DECAY := 0.14
const ENERGY_DECAY := 0.12
const AWAKE_HP_GAIN := 0.03     # langsame Heilung, solange er satt ist
# Im Schlaf
const SLEEP_ENERGY_GAIN := 0.5  # ausgeschlafen in ca. 3 Stunden
const SLEEP_HP_GAIN := 0.2
const SLEEP_HUNGER_FACTOR := 0.5
const SLEEP_MOOD_FACTOR := 0.3
const STARVING_HP_LOSS := 0.1   # pro Minute bei leerem Magen

# Welt
const BOSS_HOUR := 21                 # Boss kommt jeden Tag um 21:00 Uhr
const BOSS_WARNING_SECONDS := 60 * 60 # so lange vorher kommt die Warnung "Boss in der Nähe"
const AREA_CHANGE_FROM_HOUR := 7      # 1–2 Gebietswechsel zwischen 7 und 20 Uhr
const AREA_CHANGE_TO_HOUR := 20
const ITEM_FIND_CHANCE_PER_HOUR := 0.03
const MERCHANT_CHANCE_PER_HOUR := 0.03
const MERCHANT_ON_AREA_CHANGE := 0.25
const MERCHANT_STAY_SECONDS := 2 * 60 * 60
const BASE_ATTACK := 8
const BASE_DEFENSE := 0

const MAX_OFFLINE_SECONDS := 24 * 60 * 60
const AUTOSAVE_SECONDS := 5.0
const STEP_SECONDS := 60.0

var pet_name := "Ritter"
var hp := 100.0
var hunger := 80.0   # 100 = satt
var mood := 80.0
var energy := 80.0
var sleeping := false
var alive := true
var lives := 1
var area := ""
var gold := 10
var inventory: Array = []     # Item-IDs, höchstens INVENTORY_SIZE
var weapon := ""
var armor := ""
var merchant_until := 0.0
var merchant_stock: Array = []
var log_entries: Array = []   # [{ "t": unix, "text": "..." }], neueste zuerst
var born_at := 0.0
var last_update := 0.0
var last_boss_day := ""       # Tag des letzten Boss-Kampfs (damit er nur einmal kommt)
var last_warning_day := ""    # Tag der letzten Boss-Warnung
var log_seen := 0.0           # bis wann der Spieler das Tagebuch gelesen hat
var time_offset := 0.0        # Testmodus: so viele Sekunden läuft die Spieluhr voraus

## Text, der beim Start einmal angezeigt wird.
var welcome_message := ""
## Wie viele Tagebuch-Einträge passiert sind, während der Spieler weg war.
var unread_events := 0

var _save_timer := 0.0
var _sim_time := 0.0      # Zeitpunkt, bis zu dem die Welt simuliert wurde
var _live := false        # true = Ereignisse passieren gerade vor den Augen des Spielers
var _accum := 0.0
var _clock := -1.0        # simulierte Uhrzeit beim Nachrechnen (sonst -1 = jetzt)


func _ready() -> void:
	randomize()
	load_game()


func _process(delta: float) -> void:
	_tick_values(delta)
	_accum += delta
	_live = true
	while _accum >= STEP_SECONDS:
		_accum -= STEP_SECONDS
		_world_step(_sim_time, _sim_time + STEP_SECONDS)
		_sim_time += STEP_SECONDS
	_live = false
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


# --- Werte ------------------------------------------------------------------

func _tick_values(seconds: float) -> void:
	if not alive:
		return
	var minutes := seconds / 60.0
	if sleeping:
		energy += SLEEP_ENERGY_GAIN * minutes
		hp += SLEEP_HP_GAIN * minutes
		hunger -= HUNGER_DECAY * SLEEP_HUNGER_FACTOR * minutes
		mood -= MOOD_DECAY * SLEEP_MOOD_FACTOR * minutes
		if energy >= MAX_VALUE:
			sleeping = false
	else:
		hunger -= HUNGER_DECAY * minutes
		energy -= ENERGY_DECAY * minutes
		var mood_factor := 1.0
		if hunger < 25.0:
			mood_factor += 1.0
		if energy < 15.0:
			mood_factor += 0.5
		mood -= MOOD_DECAY * mood_factor * minutes
		if hunger > 30.0:
			hp += AWAKE_HP_GAIN * minutes
	if hunger <= 0.0:
		hp -= STARVING_HP_LOSS * minutes
	_clamp_values()
	if hp <= 0.0:
		_die("ist verhungert")


func _clamp_values() -> void:
	hp = clampf(hp, 0.0, MAX_VALUE)
	hunger = clampf(hunger, 0.0, MAX_VALUE)
	mood = clampf(mood, 0.0, MAX_VALUE)
	energy = clampf(energy, 0.0, MAX_VALUE)


# --- Welt-Simulation --------------------------------------------------------

## Ein Simulationsschritt von t0 bis t1 (Unix-Zeit): Zeitplan und Zufall.
func _world_step(t0: float, t1: float) -> void:
	if not alive:
		return
	var hours := (t1 - t0) / 3600.0

	# Feste Termine des Tages: Gebietswechsel und Boss
	for change_time in _area_change_times(t1):
		if change_time > t0 and change_time <= t1:
			change_area(t1)
	var boss_time := _local_day_start(t1) + BOSS_HOUR * 3600.0
	var day := _day_key(t1)
	var warn_time := boss_time - BOSS_WARNING_SECONDS
	if warn_time > t0 and warn_time <= t1 and last_warning_day != day and last_boss_day != day:
		boss_warning(t1)
	if boss_time > t0 and boss_time <= t1 and last_boss_day != day:
		last_boss_day = day
		fight("boss", t1)
		if not alive:
			return

	# Händler zieht wieder weiter
	if merchant_until > 0.0 and t1 >= merchant_until:
		merchant_until = 0.0
		merchant_stock.clear()
		add_log("Der Händler ist weitergezogen.", t1)
		state_changed.emit()

	# Zufall
	var danger := Areas.danger(area) * (0.5 if sleeping else 1.0)
	if randf() < danger * hours:
		fight("goblin", t1)
	elif randf() < ITEM_FIND_CHANCE_PER_HOUR * hours:
		find_item(t1)
	elif merchant_until == 0.0 and randf() < MERCHANT_CHANCE_PER_HOUR * hours:
		summon_merchant(t1)


## Warnung: Der Boss ist in der Nähe (kommt um BOSS_HOUR Uhr).
func boss_warning(t: float = -1.0) -> void:
	if t < 0.0:
		t = _now()
	last_warning_day = _day_key(t)
	add_log("Ein Boss ist in der Nähe! Er kommt um %d:00 Uhr. Heile und stärke deinen Ritter." % BOSS_HOUR, t, true)
	_emit({"type": "boss_warning"})


## Ist gerade eine Boss-Warnung aktiv (zwischen Warnung und Boss)?
func boss_near() -> bool:
	var now := _now()
	var boss_time := _local_day_start(now) + BOSS_HOUR * 3600.0
	var day := _day_key(now)
	return now >= boss_time - BOSS_WARNING_SECONDS and now < boss_time and last_boss_day != day


func change_area(t: float = -1.0) -> void:
	if t < 0.0:
		t = _now()
	area = Areas.random_id(area)
	sleeping = false
	add_log("Ist weitergezogen: %s." % Areas.display_name(area), t)
	_emit({"type": "area"})
	if merchant_until == 0.0 and randf() < MERCHANT_ON_AREA_CHANGE:
		summon_merchant(t)


func summon_merchant(t: float = -1.0) -> void:
	if t < 0.0:
		t = _now()
	merchant_until = t + MERCHANT_STAY_SECONDS
	merchant_stock.clear()
	for i in range(3):
		merchant_stock.append(Items.random_id())
	add_log("Ein Händler ist aufgetaucht. Er bleibt eine Weile.", t)
	_emit({"type": "merchant"})


func find_item(t: float = -1.0) -> void:
	if t < 0.0:
		t = _now()
	var id := Items.random_id()
	_give_item(id, "Beim Umherwandern gefunden: %s." % Items.display_name(id), t)


## Ein Kampf wird sofort ausgewürfelt. Die Oberfläche spielt ihn danach ab.
func fight(enemy_id: String, t: float = -1.0) -> Dictionary:
	if t < 0.0:
		t = _now()
	var enemy := Enemies.get_enemy(enemy_id)
	var enemy_name: String = enemy["name"]
	var was_sleeping := sleeping
	sleeping = false
	var enemy_hp: float = enemy["hp"]
	var dmg_taken := 0.0
	var rounds := 0
	var strength := 1.0
	if energy < 20.0:
		strength = 0.6   # müde Ritter schlagen schwach zu
	if was_sleeping:
		strength *= 0.8  # im Schlaf überrascht
	while enemy_hp > 0.0 and hp > 0.0 and rounds < 50:
		rounds += 1
		enemy_hp -= get_attack() * strength * randf_range(0.8, 1.2)
		if enemy_hp <= 0.0:
			break
		var hit: float = maxf(1.0, float(enemy["attack"]) - get_defense()) * randf_range(0.8, 1.2)
		hp -= hit
		dmg_taken += hit
	energy -= 8.0 + rounds
	_clamp_values()
	var won := hp > 0.0
	var result := {"type": "fight", "enemy": enemy_id, "won": won, "damage": int(round(dmg_taken)),
		"rounds": rounds, "gold": 0, "item": ""}
	if won:
		var gold_range: Vector2i = enemy["gold"]
		var g := randi_range(gold_range.x, gold_range.y)
		gold += g
		result["gold"] = g
		mood += 5.0
		_clamp_values()
		var text := "Hat gegen %s gekämpft und gewonnen (−%d Leben, +%d Gold)." % [enemy_name, result["damage"], g]
		if was_sleeping:
			text = "Wurde im Schlaf angegriffen! " + text
		add_log(text, t)
		if randf() < float(enemy["drop_chance"]):
			var id := Items.random_id(10 if enemy_id == "boss" else 0)
			result["item"] = id
			_give_item(id, "%s hat etwas fallen lassen: %s." % [enemy_name, Items.display_name(id)], t, false)
	else:
		add_log("Wurde von %s besiegt." % enemy_name, t)
	_emit(result)
	if not won:
		_die("ist im Kampf gegen %s gefallen" % enemy_name, t)
	return result


func _give_item(id: String, text: String, t: float, emit := true) -> void:
	if inventory.size() < INVENTORY_SIZE:
		inventory.append(id)
		add_log(text, t)
	else:
		add_log(text + " Kein Platz im Rucksack, liegen gelassen.", t)
	if emit:
		_emit({"type": "item", "item": id})


func _die(reason: String, t: float = -1.0) -> void:
	if not alive:
		return
	if t < 0.0:
		t = _clock if _clock >= 0.0 else _now()
	alive = false
	sleeping = false
	hp = 0.0

	add_log("%s %s." % [pet_name, reason], t)
	_emit({"type": "death"})
	save_game()


## Permadeath: Der alte Ritter ist für immer tot. Ein neuer Ritter wird erweckt,
## alles beginnt von vorn (auch Gold). Nur die Zahl der Ritter wird mitgezählt.
func revive() -> void:
	var number := lives + 1
	var last_words := ""
	if not log_entries.is_empty():
		last_words = str(log_entries[0]["text"])
	reset()
	lives = number
	log_entries.clear()
	if last_words != "":
		add_log("Sein Vorgänger: " + last_words)
	add_log("Du hast den %d. Ritter auf dem Schlachtfeld erweckt." % lives)
	log_seen = _now()
	_changed()


# --- Zeitplan ---------------------------------------------------------------

## Unix-Zeit in lokale Zeit (Zeitzone des Geräts) umrechnen.
func _local(t: float) -> float:
	return t + float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0


func _local_day_start(t: float) -> float:
	var lt := _local(t)
	return floorf(lt / 86400.0) * 86400.0 - (lt - t)


func _day_key(t: float) -> String:
	return str(int(floorf(_local(t) / 86400.0)))


## 1–2 Zeitpunkte pro Tag, an denen der Ritter weiterzieht (fest pro Datum).
func _area_change_times(t: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gebiet-" + _day_key(t))
	var count := rng.randi_range(1, 2)
	var start := _local_day_start(t)
	var times := []
	for i in range(count):
		times.append(start + rng.randf_range(AREA_CHANGE_FROM_HOUR, AREA_CHANGE_TO_HOUR) * 3600.0)
	return times


## Text für den Testmodus: wann kommt was?
func next_boss_hint() -> String:
	var now := _now()
	var boss := _local_day_start(now) + BOSS_HOUR * 3600.0
	if boss <= now or last_boss_day == _day_key(now):
		boss += 86400.0
	var changes := []
	for t in _area_change_times(now):
		var mark := " (vorbei)" if t <= now else ""
		changes.append(format_time(t).substr(3) + mark)
	return "Nächster Boss: %s. Gebietswechsel heute: %s." % [format_time(boss), ", ".join(changes)]


# --- Aktionen des Spielers --------------------------------------------------

func feed() -> String:
	if not alive:
		return ""
	if sleeping:
		return "Pssst... er schläft."
	if hunger > 92.0:
		mood -= 5.0
		_clamp_values()
		return "Ich bin satt."
	hunger += 25.0
	mood += 3.0
	_clamp_values()
	_changed()
	return "Danke für die Speise."


func play() -> String:
	if not alive:
		return ""
	if sleeping:
		return "Pssst... er schläft."
	if energy < 10.0:
		return "Zu müde zum Trainieren..."
	if hunger < 10.0:
		return "Ich hab zu viel Hunger!"
	mood += 20.0
	energy -= 10.0
	hunger -= 5.0
	_clamp_values()
	_changed()
	return "Für dich, mein Gott!"


func toggle_sleep() -> String:
	if not alive:
		return ""
	sleeping = not sleeping
	_changed()
	return "Gute Nacht..." if sleeping else "Ich bin wach."


func pet() -> String:
	if not alive:
		return "..."
	if sleeping:
		return "Zzz..."
	mood += 2.0
	_clamp_values()
	return "...danke."


# --- Inventar ---------------------------------------------------------------

func get_attack() -> float:
	return BASE_ATTACK + float(Items.get_item(weapon).get("attack", 0))


func get_defense() -> float:
	return BASE_DEFENSE + float(Items.get_item(armor).get("defense", 0))


func use_item(index: int) -> String:
	if index < 0 or index >= inventory.size():
		return ""
	var id: String = inventory[index]
	var it := Items.get_item(id)
	match it.get("type", ""):
		"food", "potion":
			if not alive:
				return "Er kann nichts mehr zu sich nehmen..."
			hp += it.get("hp", 0)
			hunger += it.get("hunger", 0)
			mood += it.get("mood", 0)
			energy += it.get("energy", 0)
			_clamp_values()
			inventory.remove_at(index)
			_changed()
			return "%s benutzt." % it["name"]
		"weapon":
			inventory.remove_at(index)
			if weapon != "":
				inventory.append(weapon)
			weapon = id
			_changed()
			return "%s ausgerüstet." % it["name"]
		"armor":
			inventory.remove_at(index)
			if armor != "":
				inventory.append(armor)
			armor = id
			_changed()
			return "%s angelegt." % it["name"]
	return "Das kann man nicht benutzen. Vielleicht will es ein Händler."


func unequip(slot: String) -> String:
	var id := weapon if slot == "weapon" else armor
	if id == "":
		return ""
	if inventory.size() >= INVENTORY_SIZE:
		return "Kein Platz im Rucksack."
	inventory.append(id)
	if slot == "weapon":
		weapon = ""
	else:
		armor = ""
	_changed()
	return "%s abgelegt." % Items.display_name(id)


func drop_item(index: int) -> String:
	if index < 0 or index >= inventory.size():
		return ""
	var id: String = inventory[index]
	inventory.remove_at(index)
	_changed()
	return "%s weggeworfen." % Items.display_name(id)


func merchant_here() -> bool:
	return merchant_until > _now()


func sell_price(id: String) -> int:
	return int(Items.get_item(id).get("value", 0))


func buy_price(id: String) -> int:
	return sell_price(id) * 2


func sell_item(index: int) -> String:
	if not merchant_here() or index < 0 or index >= inventory.size():
		return ""
	var id: String = inventory[index]
	var price := sell_price(id)
	inventory.remove_at(index)
	gold += price
	_changed()
	return "%s für %d Gold verkauft." % [Items.display_name(id), price]


func buy_item(stock_index: int) -> String:
	if not merchant_here() or stock_index < 0 or stock_index >= merchant_stock.size():
		return ""
	var id: String = merchant_stock[stock_index]
	var price := buy_price(id)
	if gold < price:
		return "Nicht genug Gold."
	if inventory.size() >= INVENTORY_SIZE:
		return "Kein Platz im Rucksack."
	gold -= price
	merchant_stock.remove_at(stock_index)
	inventory.append(id)
	_changed()
	return "%s gekauft." % Items.display_name(id)


# --- Tagebuch ---------------------------------------------------------------

func add_log(text: String, t: float = -1.0, important := false) -> void:
	if t < 0.0:
		t = _now()
	# Nach Zeit sortiert einfügen (neueste zuerst)
	var pos := 0
	while pos < log_entries.size() and float(log_entries[pos]["t"]) > t:
		pos += 1
	log_entries.insert(pos, {"t": t, "text": text})
	if log_entries.size() > LOG_SIZE:
		log_entries.resize(LOG_SIZE)
	if not _live:
		unread_events += 1
	Notifier.notify(pet_name, text, important)


func count_new_log() -> int:
	var n := 0
	for e in log_entries:
		if float(e["t"]) > log_seen:
			n += 1
	return n


func mark_log_seen() -> void:
	log_seen = _now()
	unread_events = 0
	save_game()


func format_time(t: float) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(_local(t)))
	var days := ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"]
	return "%s %02d:%02d" % [days[d["weekday"]], d["hour"], d["minute"]]


# --- Abfragen ---------------------------------------------------------------

## "dead", "sleeping", "sad", "happy" oder "ok"
func get_condition() -> String:
	if not alive:
		return "dead"
	if sleeping:
		return "sleeping"
	if minf(minf(hunger, hp), minf(mood, energy)) < 25.0:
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


# --- Testmodus --------------------------------------------------------------

func debug_fight(enemy_id: String) -> void:
	if not alive:
		return
	_live = true
	fight(enemy_id)
	_live = false
	save_game()


func debug_boss_warning() -> void:
	_live = true
	boss_warning()
	_live = false
	save_game()


func debug_area() -> void:
	_live = true
	change_area()
	_live = false
	save_game()


func debug_merchant() -> void:
	_live = true
	summon_merchant()
	_live = false
	save_game()


func debug_item() -> void:
	_live = true
	find_item()
	_live = false
	save_game()


## Spult die Welt vor: Die Spieluhr läuft danach um so viel voraus (nur Testmodus).
func debug_skip(seconds: float) -> void:
	unread_events = 0
	var now := _now()
	log_seen = minf(log_seen, now)
	_simulate_offline_from(now, now + seconds)
	time_offset += seconds
	_sim_time = _now()
	_changed()


func full_restore() -> void:
	alive = true
	hp = MAX_VALUE
	hunger = MAX_VALUE
	mood = MAX_VALUE
	energy = MAX_VALUE
	sleeping = false
	_changed()


func give_gold(amount: int) -> void:
	gold += amount
	_changed()


func reset() -> void:
	time_offset = 0.0
	pet_name = "Ritter"
	hp = MAX_VALUE
	hunger = 80.0
	mood = 80.0
	energy = 80.0
	sleeping = false
	alive = true
	lives = 1
	gold = 10
	inventory = ["brot", "heiltrank"]
	weapon = ""
	armor = ""
	merchant_until = 0.0
	merchant_stock = []
	log_entries = []
	area = Areas.random_id()
	born_at = _now()
	last_update = born_at
	_sim_time = born_at
	last_boss_day = ""
	add_log("Du hast einen gefallenen Ritter auf dem Schlachtfeld erweckt.")
	log_seen = _now()
	unread_events = 0
	_changed()


# --- Speichern & Laden ------------------------------------------------------

func save_game() -> void:
	last_update = _now()
	var data := {
		"version": 2,
		"pet_name": pet_name, "hp": hp, "hunger": hunger, "mood": mood, "energy": energy,
		"sleeping": sleeping, "alive": alive, "lives": lives, "area": area, "gold": gold,
		"inventory": inventory, "weapon": weapon, "armor": armor,
		"merchant_until": merchant_until, "merchant_stock": merchant_stock,
		"log": log_entries, "born_at": born_at, "last_update": last_update,
		"last_boss_day": last_boss_day, "last_warning_day": last_warning_day, "log_seen": log_seen, "time_offset": time_offset,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()


func load_game() -> void:
	var data = null
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		reset()
		welcome_message = "Wer... hat mich geweckt?"
		return
	pet_name = str(data.get("pet_name", pet_name))
	if pet_name == "Seelchen":
		pet_name = "Ritter"
	hp = float(data.get("hp", MAX_VALUE))
	hunger = float(data.get("hunger", hunger))
	mood = float(data.get("mood", mood))
	energy = float(data.get("energy", energy))
	sleeping = bool(data.get("sleeping", false))
	alive = bool(data.get("alive", true))
	lives = int(data.get("lives", 1))
	area = str(data.get("area", ""))
	if not Areas.LIST.has(area):
		area = Areas.random_id()
	gold = int(data.get("gold", 10))
	inventory = _valid_items(data.get("inventory", []))
	weapon = str(data.get("weapon", ""))
	armor = str(data.get("armor", ""))
	merchant_until = float(data.get("merchant_until", 0.0))
	merchant_stock = _valid_items(data.get("merchant_stock", []))
	var saved_log = data.get("log", [])
	log_entries = saved_log if typeof(saved_log) == TYPE_ARRAY else []
	born_at = float(data.get("born_at", _now()))
	last_update = float(data.get("last_update", _now()))
	last_boss_day = str(data.get("last_boss_day", ""))
	last_warning_day = str(data.get("last_warning_day", ""))
	log_seen = float(data.get("log_seen", last_update))
	time_offset = float(data.get("time_offset", 0.0))

	var away := _now() - last_update
	unread_events = 0
	_simulate_offline_from(last_update, _now())
	_sim_time = _now()
	if not alive:
		welcome_message = "..."
	elif unread_events > 0:
		welcome_message = "Mein Gott, es ist einiges passiert."
	elif away > 60.0 * 30.0:
		welcome_message = "Da bist du ja wieder."
	else:
		welcome_message = "Hallo."
	save_game()


func _simulate_offline_from(t0: float, t1: float) -> void:
	t0 = maxf(t0, t1 - MAX_OFFLINE_SECONDS)
	var t := t0
	while t < t1 and alive:
		var step := minf(STEP_SECONDS, t1 - t)
		_clock = t + step
		_tick_values(step)
		_world_step(t, t + step)
		t += step
	_clock = -1.0


func _valid_items(list) -> Array:
	var out := []
	if typeof(list) == TYPE_ARRAY:
		for id in list:
			if Items.LIST.has(str(id)):
				out.append(str(id))
	return out


func _emit(event: Dictionary) -> void:
	event["live"] = _live
	event_happened.emit(event)
	state_changed.emit()


func _changed() -> void:
	save_game()
	state_changed.emit()


func _now() -> float:
	return Time.get_unix_time_from_system() + time_offset


## Aktuelle Spielzeit (Unix-Zeit, im Testmodus evtl. vorgespult).
func now() -> float:
	return _now()
