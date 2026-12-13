# Gotchi Souls

Ein kleines Tamagotchi-Spiel für das Handy, gebaut mit Godot 4.8.
Du bist ein Gott, der einem gefallenen Ritter neues Leben geschenkt hat. Du pflegst ihn: füttern, trainieren, schlafen legen.

**Spielen im Browser:** https://theschredder.github.io/gotchi-souls/

## Wie es funktioniert

- Bei jedem Push baut GitHub Actions (`.github/workflows/deploy.yml`) automatisch
  die Web-Version und veröffentlicht sie auf GitHub Pages.
- Der Spielstand wird im Browser gespeichert. Die Werte sinken auch weiter,
  während das Spiel zu ist (bis zu 12 Stunden werden nachgerechnet).

## Spielablauf

- Der Ritter lebt in Echtzeit weiter, auch wenn das Spiel zu ist (bis zu 24 Stunden werden nachgerechnet).
- 1–2 Mal pro Tag zieht er in ein anderes Gebiet. Jedes Gebiet hat eine eigene Gefahr (Goblin-Begegnungen).
- Jeden Tag um 21:00 Uhr kommt der Boss. Eine Stunde vorher (20:00) warnt eine Benachrichtigung „Ein Boss ist in der Nähe“. Er lässt immer ein Item fallen.
- Kämpfe laufen automatisch ohne Eingabe. Der Spieler pflegt und heilt nur.
- Items sind selten. Der Rucksack hat nur 4 Plätze, dazu je ein Platz für Waffe und Rüstung.
- Manchmal taucht ein Händler auf (kaufen und verkaufen).
- **Permadeath:** Stirbt der Ritter, ist er für immer weg. Man erweckt einen neuen Ritter und alles beginnt von vorn (auch Gold). Nur die Zahl der Ritter wird mitgezählt.
- Oben rechts gibt es einen **Testmodus**, um Kämpfe, Boss, Gebietswechsel, Händler usw. sofort auszulösen.

## Aufbau

- `scenes/main.tscn` – Hauptszene
- `scripts/main.gd` – Bildschirm mit Werten, Ritter und Knöpfen
- `scripts/pet.gd` – Ritter-Figur mit Animationen aus `assets/characters/knight.png`
- `scripts/game_state.gd` – Werte, Welt-Simulation, Kämpfe, Inventar, Speichern (Autoload `Game`)
- `scripts/areas.gd`, `scripts/items.gd`, `scripts/enemies.gd` – Gebiete, Gegenstände, Gegner (hier lassen sich Werte leicht ändern)
- `scripts/notifier.gd` – Benachrichtigungen (Browser; später Android)
