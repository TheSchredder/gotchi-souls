class_name Items
## Alle Gegenstände. Neues Item: Bild nach assets/items/ legen und hier eintragen.
## type: food, potion, weapon, armor, valuable
## weight: wie oft es gefunden wird (höher = häufiger), value: Verkaufspreis beim Händler

const LIST := {
	"brot": {"name": "Brot", "type": "food", "hunger": 40, "value": 3, "weight": 10,
		"desc": "Hartes, aber sättigendes Brot."},
	"kaese": {"name": "Käse", "type": "food", "hunger": 30, "mood": 5, "value": 4, "weight": 8,
		"desc": "Riecht streng. Schmeckt gut."},
	"fleisch": {"name": "Fleisch", "type": "food", "hunger": 60, "hp": 5, "value": 6, "weight": 6,
		"desc": "Ein großes Stück Fleisch."},
	"heiltrank": {"name": "Heiltrank", "type": "potion", "hp": 50, "value": 10, "weight": 7,
		"desc": "Heilt 50 Leben."},
	"ausdauertrank": {"name": "Ausdauertrank", "type": "potion", "energy": 50, "value": 8, "weight": 6,
		"desc": "Gibt 50 Energie."},
	"gegengift": {"name": "Seelenelixier", "type": "potion", "hp": 25, "mood": 30, "value": 12, "weight": 4,
		"desc": "Heilt 25 Leben und hebt die Laune."},
	"schwert": {"name": "Schwert", "type": "weapon", "attack": 4, "value": 12, "weight": 5,
		"desc": "Ein einfaches Schwert. Angriff +4."},
	"axt": {"name": "Streitaxt", "type": "weapon", "attack": 7, "value": 20, "weight": 3,
		"desc": "Schwer und brutal. Angriff +7."},
	"langschwert": {"name": "Langschwert", "type": "weapon", "attack": 11, "value": 35, "weight": 1,
		"desc": "Die Klinge eines Helden. Angriff +11."},
	"lederwams": {"name": "Lederwams", "type": "armor", "defense": 2, "value": 10, "weight": 5,
		"desc": "Leichte Rüstung. Verteidigung +2."},
	"wappenschild": {"name": "Wappenschild", "type": "armor", "defense": 3, "value": 14, "weight": 4,
		"desc": "Ein Schild mit Lilienwappen. Verteidigung +3."},
	"kettenhemd": {"name": "Kettenhemd", "type": "armor", "defense": 4, "value": 22, "weight": 2,
		"desc": "Schwer, aber sicher. Verteidigung +4."},
	"sonnenschild": {"name": "Sonnenschild", "type": "armor", "defense": 6, "value": 32, "weight": 1,
		"desc": "Ein heiliger Schild. Verteidigung +6."},
	"goldring": {"name": "Goldring", "type": "valuable", "value": 25, "weight": 3,
		"desc": "Wertvoll. Der Händler mag so etwas."},
	"perle": {"name": "Perle", "type": "valuable", "value": 18, "weight": 3,
		"desc": "Schimmert im Licht."},
	"amethyst": {"name": "Amethyst", "type": "valuable", "value": 30, "weight": 2,
		"desc": "Ein violetter Edelstein."},
	"schaedel": {"name": "Alter Schädel", "type": "valuable", "value": 5, "weight": 4,
		"desc": "Wer das wohl war?"},
	"muenzen": {"name": "Alte Münzen", "type": "valuable", "value": 15, "weight": 4,
		"desc": "Münzen aus einem vergessenen Reich."},
}

const TYPE_NAMES := {
	"food": "Essen", "potion": "Trank", "weapon": "Waffe", "armor": "Rüstung", "valuable": "Wertsache",
}


static func get_item(id: String) -> Dictionary:
	return LIST.get(id, {})


static func display_name(id: String) -> String:
	return get_item(id).get("name", "?")


static func icon(id: String) -> Texture2D:
	if not LIST.has(id):
		return null
	return load("res://assets/items/%s.png" % id)


## Zufälliges Item nach Häufigkeit. min_value > 0 bevorzugt bessere Sachen (z.B. Boss).
static func random_id(min_value: int = 0) -> String:
	var total := 0.0
	var pool := []
	for id in LIST:
		var it: Dictionary = LIST[id]
		if it["value"] < min_value:
			continue
		pool.append(id)
		total += it["weight"]
	var roll := randf() * total
	for id in pool:
		roll -= LIST[id]["weight"]
		if roll <= 0.0:
			return id
	return pool[-1]
