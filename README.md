# Gotchi Souls

Ein kleines Tamagotchi-Spiel für das Handy, gebaut mit Godot 4.8.
Du bist ein Gott, der einem gefallenen Ritter neues Leben geschenkt hat. Du pflegst ihn: füttern, trainieren, schlafen legen.

**Spielen im Browser:** https://theschredder.github.io/gotchi-souls/

## Wie es funktioniert

- Bei jedem Push baut GitHub Actions (`.github/workflows/deploy.yml`) automatisch
  die Web-Version und veröffentlicht sie auf GitHub Pages.
- Der Spielstand wird im Browser gespeichert. Die Werte sinken auch weiter,
  während das Spiel zu ist (bis zu 12 Stunden werden nachgerechnet).

## Aufbau

- `scenes/main.tscn` – Hauptszene
- `scripts/main.gd` – Bildschirm mit Werten, Ritter und Knöpfen
- `scripts/pet.gd` – Ritter-Figur mit Animationen aus `assets/characters/knight.png`
- `scripts/game_state.gd` – Werte, Zeitablauf, Speichern (Autoload `Game`)
