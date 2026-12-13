class_name Areas
## Gebiete, in denen sich der Ritter aufhalten kann.
## Neues Gebiet: Bild nach assets/backgrounds/ legen und hier eintragen.

const LIST := {
	"knochenwueste": {"name": "Knochenwüste", "image": "res://assets/backgrounds/knochenwueste.jpg"},
	"kerker": {"name": "Kerker", "image": "res://assets/backgrounds/kerker.jpg"},
	"strand": {"name": "Strand im Abendrot", "image": "res://assets/backgrounds/strand.jpg"},
	"schneegipfel": {"name": "Schneegipfel", "image": "res://assets/backgrounds/schneegipfel.jpg"},
	"burg_am_teich": {"name": "Burg am Teich", "image": "res://assets/backgrounds/burg_am_teich.jpg"},
	"verbranntes_dorf": {"name": "Verbranntes Dorf", "image": "res://assets/backgrounds/verbranntes_dorf.jpg"},
	"regenstadt": {"name": "Regenstadt", "image": "res://assets/backgrounds/regenstadt.jpg"},
}

## Wahrscheinlichkeit, dass beim Öffnen des Spiels das Gebiet wechselt.
const CHANGE_CHANCE := 0.4


static func random_id(except: String = "") -> String:
	var ids := LIST.keys().filter(func(id): return id != except)
	return ids[randi() % ids.size()]


static func display_name(id: String) -> String:
	return LIST.get(id, {}).get("name", "Unbekannt")


static func texture(id: String) -> Texture2D:
	if not LIST.has(id):
		return null
	return load(LIST[id]["image"])
