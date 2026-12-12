# Gotchi Souls

Ein kleines Tamagotchi-Spiel für das Handy, gebaut mit Godot 4.8.
Du pflegst eine kleine Seele: füttern, spielen, schlafen legen.

**Spielen im Browser:** https://theschredder.github.io/gotchi-souls/

## Wie es funktioniert

- Bei jedem Push baut GitHub Actions (`.github/workflows/deploy.yml`) automatisch
  die Web-Version und veröffentlicht sie auf GitHub Pages.
- Der Spielstand wird im Browser gespeichert. Die Werte sinken auch weiter,
  während das Spiel zu ist (bis zu 12 Stunden werden nachgerechnet).

## Aufbau

- `scenes/main.tscn` – Hauptszene
- `scripts/main.gd` – Bildschirm mit Werten, Seele und Knöpfen
- `scripts/pet.gd` – Platzhalter-Grafik der Seele (wird später durch Assets ersetzt)
- `scripts/game_state.gd` – Werte, Zeitablauf, Speichern (Autoload `Game`)
