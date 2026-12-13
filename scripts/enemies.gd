class_name Enemies
## Gegner-Werte und Animationen.

const LIST := {
	"goblin": {
		"name": "Goblin",
		"sheet": "res://assets/characters/goblin.png",
		"cell": Vector2(56, 50),
		"faces_right": true,
		"size": 0.75,           # Größe im Vergleich zum Ritter
		"art_height": 45.0,     # sichtbare Höhe im Sheet
		"hp": 22, "attack": 6,
		"gold": Vector2i(2, 7),
		"drop_chance": 0.15,    # Items sind selten
		"anims": {
			"idle": {"row": 0, "frames": 6, "fps": 6.0},
			"enter": {"row": 3, "frames": 7, "fps": 12.0},
			"attack": [{"row": 4, "frames": 6, "fps": 10.0}],
		},
	},
	"boss": {
		"name": "Sumpfbestie",
		"sheet": "res://assets/characters/boss.png",
		"cell": Vector2(106, 81),
		"faces_right": false,
		"size": 1.35,
		"art_height": 70.0,
		"hp": 70, "attack": 10,
		"gold": Vector2i(15, 30),
		"drop_chance": 1.0,     # Boss dropt immer ein Item
		"anims": {
			"idle": {"row": 0, "frames": 1, "fps": 1.0},
			"enter": {"row": 0, "frames": 1, "fps": 1.0},
			"attack": [
				{"row": 0, "frames": 4, "fps": 8.0},
				{"row": 1, "frames": 4, "fps": 8.0},
				{"row": 2, "frames": 4, "fps": 8.0},
				{"row": 3, "frames": 6, "fps": 10.0},
			],
			"death": {"row": 4, "frames": 5, "fps": 6.0},
		},
	},
}


static func get_enemy(id: String) -> Dictionary:
	return LIST.get(id, {})
