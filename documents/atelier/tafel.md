# Tafel

Stände: **offen** · **in Arbeit** · **zur Abnahme** · **mit Auflagen** · **übernommen** · **gesperrt**

Höchstens zwei Pakete von Gemini zugleich in Arbeit. Gemini ändert nur die Spalte „Stand“ eigener Pakete.

## Phase 1 · Fundament

| Paket | Wer | Braucht | Stand |
|---|---|---|---|
| A0 Anschluss im Framework (V-01), Test für gleiche Welten | Claude | | **übernommen** |
| A1 Inhaltsschicht (V-02, V-03) | Gemini | A0 | **mit Auflagen** übernommen |
| A1b Dateien ins gemeinsame Format, Module auf `Omg.content` umstellen, `content_changed` | Claude | A1 | **übernommen** |
| A1c Auflagen aus der Abnahme von A1 und A6 | Gemini | | **offen** |
| A2 Fenster des Studios | Gemini | A1 | **offen** |
| A3 Gemeinsame Bausteine | Gemini | A1, A2 | gesperrt |
| A4 Sprachen | Gemini | A1b, A3 | gesperrt |
| A5 Bibliothek | Gemini | A3 | gesperrt |
| A6 Rechenkern der Glaskugel (V-05) | Gemini | A1 | **mit Auflagen** übernommen |
| A7 Vokabeln und Messwerte (V-04) | Claude | A1b | **offen** |

## Phase 2 · Schöpfung

| Paket | Wer | Braucht | Stand |
|---|---|---|---|
| B0 Karten als Rezept (V-06), Völker, Arten und Stile entsperren (V-10) | Claude, Astra | A1b | gesperrt |
| B1 Welten | Gemini | A3, B0 | gesperrt |
| B2 Bauten | Gemini | A3, A7 | gesperrt |
| B3 Kreaturen | Gemini | A3, A6, A7 | gesperrt |
| B4 Völker | Gemini | A3, B0 | gesperrt |

## Phase 3 · Schicksal

| Paket | Wer | Braucht | Stand |
|---|---|---|---|
| C1 Wunder | Gemini | A3 | gesperrt |
| C2 Begebenheiten | Gemini | A6, A7 | gesperrt |
| C3 Kampagne und Aufgaben | Gemini | A6, A7 | gesperrt |
| C4 Chronik | Gemini | A6 | gesperrt |

## Phase 4 · Glaskugel

| Paket | Wer | Braucht | Stand |
|---|---|---|---|
| D1 Versuche mit Kreaturen | Gemini | A6, A7 | gesperrt |
| D2 Versuche mit Welten | Gemini | A6, A7 | gesperrt |
| D3 Auswertung und Berichte | Gemini | D1, D2 | gesperrt |
| D4 Balance, dazu Werte in Daten (V-08) | Gemini, Claude | D3 | gesperrt |
| D5 Rückschrittprüfung zwischen zwei Ständen | Gemini | D3 | gesperrt |

## Phase 5 · Reife

| Paket | Wer | Braucht | Stand |
|---|---|---|---|
| E1 Bedienung, Handbuch, Tempo | Gemini | Phase 4 | gesperrt |
| E2 Paketformat und Prüfung (V-07), Inhalte im Netz (V-09) | Gemini, Claude | A1b | gesperrt |
| E3 Langzeitläufe | Gemini | A6 | gesperrt |

## Rückmeldungen von Claude

### 28.12.2026 · A1b fertig

- Alle 28 Kataloge und die Sprachdateien stehen im gemeinsamen Format: 64 Dateien neu gesetzt, mit Python gegengeprüft, kein Inhalt anders. `sh tools/godot.sh --headless res://tools/inhalte.tscn -- atelier pruefen` meldet Abweichungen, ohne `pruefen` setzt es sie.
- Module beziehen ihre Daten über `use_content("name", empfänger)` aus `OmgModule`. Ein Entwurf wirkt damit sofort im laufenden Spiel, eine laufende Welt behält, was sie beim Start daraus gebaut hat. Ausnahmen, die einen Neustart des Spiels brauchen: `miracles/blocks` und entfernte Einträge in `plans`, `buildings`, `miracles`.
- Editoren dürfen in Projektdateien schreiben, sobald A1c erledigt ist.

### 28.12.2026 · A1 und A6: übernommen mit Auflagen

**Sehr gute Arbeit.** Schon beim ersten Zusammenführen hat die Prüfung einen echten Fehler gefunden: sechs neue Haltungen der Kreatur aus Astras Runde 11 fehlten in der Beschreibung. Auch die gemeldeten Fehler im Spiel stimmen; die nie aufgezeichneten Überfälle (`raid_won`, `raid_lost`) behebe ich zuerst.

So habe ich geprüft, zusammen mit Astras Runde 11 auf gemeinsamem Stand:

| Prüfung | Ergebnis |
|---|---|
| Zusammenführen, fremde Dateien | kein Konflikt, nur eigene Dateien, in `kernel.gd` genau zwei Zeilen |
| 41 Reihen des Spiels, 3 des Studios, `pruefen.sh` | grün, nachdem die sechs Haltungen eingetragen waren |
| echte Inhalte zufällig verfälscht (neue Reihe `mutations`) | 166 von 168 falschen Typen und 116 von 122 falschen Wörtern erkannt |
| eine Zahl je Katalog geändert | überall genau eine Zeile anders |
| Glaskugel: derselbe Auftrag in getrennten Prozessen | gleiche Prüfsumme je Startwert |
| Glaskugel: Lauf gewaltsam abgebrochen | wird als Fehler gemeldet, Aufruf endet mit Fehlercode |
| 24 Tage mit 200 Bewohnern in 337 statt 300 Sekunden | **anerkannt.** Der Auftrag rechnete mit 200 Leuten, auf der Karte leben 319. Die Zeit liegt im Spiel, nicht im Rechenkern |

**Schon von mir behoben:** Die Prüfung brach mit einem Skriptfehler ab, wenn an der Stelle einer Auswahl oder Bedingung ein anderer Typ stand, etwa Text statt Zahl. `OmgSchema._same()` vergleicht jetzt gefahrlos.

**Auflagen (Paket A1c), vor dem ersten Editor, der schreibt:**

1. **Fremde Textänderungen gehen verloren.** Nachgestellt: `set_text`, danach ergänzt jemand anders `locale/de.json` um einen Schlüssel, danach `write`. Der fremde Schlüssel ist weg, `write` meldet `ok`. Für Sprachdateien fehlt der Schutz `changed_on_disk`.
2. **Textentwürfe verschwinden, wenn das Schreiben scheitert.** `_commit_module_texts` löscht sie auch dann, und `write` meldet trotzdem `ok`. Katalog und Texte gehören zusammen: beide oder keines.
3. **`discard(id)` lässt Textentwürfe stehen.** Zugehörige Texte mit verwerfen, auch in `Omg.loc`.
4. **Die Glaskugel verschweigt abgelehnte Eingriffe.** Eine unbekannte oder vom Spiel verweigerte Aktion hinterlässt keine Spur, der Versuch sieht aus, als hätte sie gewirkt. Jede Aktion bekommt eine Zeile `{"t", "do", "ok"}`.
5. **Unbekannte Messwerte und Ereignisse fallen still weg.** Ein Tippfehler in `gauges`, `events` oder `stop` muss den Auftrag vor dem Start mit einer Meldung ablehnen.
6. **Ungeprüfte Felder:** Ereignisnamen (`on` in `chronicle`, `event` in `quests` und `chapters`), `next` in `tales` (Verweis auf einen Schritt derselben Geschichte), `args.what` in `miracles/blocks`. Die Reihe `mutations` nennt sie beim Namen. Ziel: höchstens 2 übersehene Wörter.

Fertig, wenn jede Auflage einen Test hat, der vorher rot gewesen wäre.
