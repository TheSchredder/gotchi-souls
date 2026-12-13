# Gotchi Souls – Vision & Ideensammlung

Gesammelte Ideen von valle. Noch nicht umgesetzt, dient als Richtung für die Architektur.

## Grundidee
- Du bist ein **Gott**, der einem **gefallenen Ritter/Soldaten** auf dem Schlachtfeld
  ein neues Leben schenkt.
- Der Ritter **wandert langsam allein durch die Welt**: mal kämpft er, mal nicht.
- Man **schaut ein paar Mal am Tag rein** und sieht, was passiert ist. Entschleunigtes Spiel.

## Stimmung
- **Unheimlich** und **ziemlich hart**.
- **Tod ist eine Spielmechanik**: man lernt durch Sterben, wie, wo und was gefährlich ist.
- Gleichzeitig gibt es **schöne, ruhige Momente**.

## Pflege (Tamagotchi-Anteil)
Beispiele für Eingriffe beim Reinschauen:
- Blut vom Schwert wischen
- Gegenmittel/Gegenstand geben, weil er im **Giftsumpf** steckt und Leben verliert
- Heilen
- Ihm eine Pause gönnen

## Zufallsbegegnungen
Beim Reinschauen findet man ihn in wechselnden Situationen, z.B.:
- Er **kämpft** gerade gegen irgendwelche Viecher
- Er schaut über eine **wunderschöne Landschaft** und erzählt halbpoetische Dinge
- Er **spricht mit dir, dem Gott**, weil du ihn geweckt hast. Du bist sein Ansprechpartner.

## Folgen für die Technik (Notizen von Claude)
- Spielfigur = wiederbelebter Ritter (statt Geist-Platzhalter); Werte wie Leben, Erschöpfung,
  Zustand der Ausrüstung, Vergiftung o.ä.
- **Simulation während man weg ist**: Reise, Orte und Ereignisse werden beim Öffnen
  nachgerechnet (das Grundgerüst rechnet Werte schon offline nach).
- **Ereignis-System** (Begegnungen als Daten, z.B. JSON/Resources): Ort, Bedingungen,
  Text, Entscheidungen/Eingriffe, Folgen.
- **Tagebuch/Log** „Was ist passiert, während du weg warst“.
- **Tod & Neubeginn** mit etwas, das man behält (Wissen, Gunst des Gottes, …).

## Gegner, Items & Händler (umgesetzt, erste Version)
- **Goblins** tauchen ab und an als Gegner auf (Goblin-Sprite-Sheet vorhanden).
- **Boss**-Gegner (Sprite-Sheet mit Attack 1–4 und Death vorhanden).
- Ein Boss **dropt immer ein Item**.
- **Items**, die der Ritter finden kann (Item-Icon-Sheet vorhanden).
- Goblins können beim Besiegen **Items fallen lassen**.
- Manchmal erscheint ein **Händler**, der Items **kauft und verkauft**.

## Weitere Ideen (teilweise umgesetzt)
- **Push-Benachrichtigungen** wie bei einem echten Tamagotchi (z.B. „Dein Ritter ist im Giftsumpf!“).
  - Technik-Notiz: Die Web-Version auf GitHub Pages kann das kaum. Zuverlässig geht das mit
    einer echten Android-App (lokale Benachrichtigungen, geplant aus der Simulation).
- **Items sind selten.**
- **Inventar** zum Austauschen von Ausrüstung, aber nur **sehr wenig Platz** zum Aufbewahren.

## Tagesablauf & Gebiete (umgesetzt, erste Version)
- Der Ritter wechselt **1–2 Mal pro Tag** das Gebiet .
- Jedes Gebiet hat eine **eigene Chance auf Gegner-Begegnungen**.
- Der **Boss kommt immer am Ende des Tages**, vorerst um **21:00 Uhr** (Ortszeit des Spielers).

## Permadeath (umgesetzt)
- Stirbt der Ritter, ist er für immer tot. Ein **neuer Ritter** wird erweckt, alles beginnt von vorn.
- Kämpfe laufen **ohne Eingabe** des Spielers, man pflegt und heilt nur.
- Vor dem Boss (20:00) kommt eine **Warnung**: „Ein Boss ist in der Nähe“.
