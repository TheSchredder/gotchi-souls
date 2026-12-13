class_name Areas
## Gebiete, in denen sich der Ritter aufhalten kann.
## Neues Gebiet: Bild nach assets/backgrounds/ legen und hier eintragen.

const LIST := {
	"knochenwueste": {"danger": 0.25, "name": "Knochenwüste", "image": "res://assets/backgrounds/knochenwueste.jpg"},
	"kerker": {"danger": 0.15, "name": "Kerker", "image": "res://assets/backgrounds/kerker.jpg"},
	"strand": {"danger": 0.06, "name": "Strand im Abendrot", "image": "res://assets/backgrounds/strand.jpg"},
	"schneegipfel": {"danger": 0.15, "name": "Schneegipfel", "image": "res://assets/backgrounds/schneegipfel.jpg"},
	"burg_am_teich": {"danger": 0.05, "name": "Burg am Teich", "image": "res://assets/backgrounds/burg_am_teich.jpg"},
	"verbranntes_dorf": {"danger": 0.22, "name": "Verbranntes Dorf", "image": "res://assets/backgrounds/verbranntes_dorf.jpg"},
	"regenstadt": {"danger": 0.1, "name": "Regenstadt", "image": "res://assets/backgrounds/regenstadt.jpg"},
}

## danger = Chance pro Stunde auf eine Gegner-Begegnung in diesem Gebiet.


static func random_id(except: String = "") -> String:
	var ids := LIST.keys().filter(func(id): return id != except)
	return ids[randi() % ids.size()]


static func display_name(id: String) -> String:
	return LIST.get(id, {}).get("name", "Unbekannt")


static func danger(id: String) -> float:
	return LIST.get(id, {}).get("danger", 0.2)


static func texture(id: String) -> Texture2D:
	if not LIST.has(id):
		return null
	return load(LIST[id]["image"])
