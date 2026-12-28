# A1 · Die Inhaltsschicht

Das Studio „Der achte Tag“ und das Spiel selbst teilen sich eine gemeinsame Quelle für alle Spielinhalte: `Omg.content`. So liegen Bauten, Kreaturen, Aufgaben, Kapitel, Wunder, Völker, Begebenheiten, Chronik und Erscheinungen an genau einer Stelle – ohne doppelte Laderegeln.

## Wie Inhalte gefunden werden

Jedes Modul mit eigenen Spieldaten legt neben seinen JSON-Dateien eine Beschreibung namens `content.json` ab (für das Erscheinungsbild des Kerns liegt sie in `game/framework/content.json`). Beim Start scannt `Omg.content` nur diese Beschreibungen. Die eigentlichen Daten und Sprachdateien werden erst geladen, wenn sie wirklich gebraucht werden – das Spiel startet dadurch praktisch ohne Verzögerung.

Ein Katalog wird immer als `<modul>/<katalog>` angesprochen, zum Beispiel:

- `works/works` (alle 47 Stätten samt Selbstbau-Reihenfolge)
- `quests/quests` (Aufgaben der freien Welten)
- `life/genes` (Chromosomen und 37 Gene)
- `framework/appearance` (die drei Erscheinungen: göttlich, irdisch, höllisch)

Die Inhaltsschicht findet alle 28 Kataloge und zugehörigen Texte auch dann, wenn einzelne Spielmodule beim Start des Studios weggelassen werden (`without=…`).

## Entwürfe, Vorschau und Speichern

Im Studio verändert keine Bearbeitung sofort die Projektdateien:

1. **Entwurf setzen (`draft`):** Änderungen landen zuerst als Entwurf im Arbeitsspeicher. Das laufende Spiel und die Vorschau lesen diesen Entwurf, die Datei auf der Platte bleibt unberührt. Ein Entwurf kann jederzeit verworfen werden (`discard`). Im normalen Spiel ohne den Startparameter `atelier` sind Entwürfe und Schreiben gesperrt.
2. **Prüfen (`check`):** Vor dem Speichern prüft `OmgSchema` den gesamten Katalog gegen seine `content.json`: Feldtypen, Grenzen, erlaubte Werte, Verweise in andere Kataloge, Dateipfade unter `res://assets`, doppelte Kennungen sowie Pflicht- und Wahltexte samt Platzhaltern in allen Sprachen.
3. **Sichern und Schreiben (`write`):**
   - **Schutz vor Fremdänderungen:** Hat sich die Datei seit dem Laden auf der Platte verändert, verweigert das Studio das Schreiben mit dem Mangel `changed_on_disk`. So überschreiben sich mehrere Beteiligte nie stillschweigend.
   - **Sicherung:** Vor jedem Schreiben wandert die bisherige Fassung als Zeitstempel-Kopie nach `<Datenordner>/atelier/history/`, zusammen mit einem Eintrag in `history.jsonl` (Zeit, Katalog, geänderte Pfade, Notiz).
   - **Atomares Schreiben:** Die neue Fassung wird zuerst in eine Nebendatei geschrieben und erst danach an ihren Platz getauscht. Geänderte Texte des zugehörigen Moduls werden im selben Schritt gesichert und mitgeschrieben.

## Stufen von Mängeln

Jeder Mangel nennt seine Stufe, seinen Code, den Katalog und den genauen Pfad zum Feld, damit das Studio direkt dorthin springen kann:

| Stufe | Bedeutung | Beispiele |
|---|---|---|
| **error** | Sperrt das Speichern, bis das Problem behoben ist | kaputtes JSON mit Zeilennummer (`broken_json`), fehlendes Pflichtfeld (`missing`), falscher Typ (`type`), unerlaubter Wert (`not_in_list`), toter Verweis (`dead_ref`), fehlender Pflichttext (`missing_text`), ungleiche Platzhalter (`placeholder`), doppelte Kennung (`duplicate`), Datei extern geändert (`changed_on_disk`) |
| **warn** | Speichern bleibt erlaubt, der Hinweis bleibt sichtbar | Wert außerhalb der Grenzen (`range`), fehlende Datei (`missing_file`), fehlender Wahltext (`missing_text`), Text zu lang (`too_long`) |
| **hint** | Reine Information | unbekanntes Feld (`unknown_field`, bleibt beim Speichern erhalten), noch nicht beschriebenes Feld (`not_described`), möglicherweise ungenutzter Textschlüssel (`maybe_unused`) |

## Einheitliches Dateiformat

Damit unveränderte Dateien im Versionsverlauf ruhig bleiben und ganze Zahlen nicht als `1.0` landen, formatiert `OmgContent.format` jede gespeicherte Datei nach festen Regeln:

- UTF-8, Zeilenende LF, Einrückung mit Tabulator, abschließender Zeilenumbruch.
- Schlüssel bleiben in ihrer bisherigen Reihenfolge; Neues kommt ans Ende. Unbekannte Felder gehen nie verloren.
- Ganze Zahlen erscheinen ohne `.0`, Kommazahlen so kurz wie möglich ohne Genauigkeitsverlust.
- Einträge stehen in einer Zeile, solange sie höchstens 160 Zeichen lang sind; darüber bricht die nächste Ebene nach derselben Regel um.

## Prüfsumme

`Omg.content.digest()` berechnet eine eindeutige SHA-256-Prüfsumme über alle gültigen Inhalte – ausdrücklich ohne offene Studio-Entwürfe. Sie dient Netzspielen, Laborläufen der Glaskugel und Fehlerberichten als gemeinsamer Fingerabdruck.
