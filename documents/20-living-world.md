# 20 · Kreaturen, Völker und lebende Chroniken

Vorgabe des Projektgründers vom 28. Dezember 2026. Dieses Kapitel hält fest, was davon schon da ist, was fehlt und in welcher Reihenfolge es entsteht. Der Stand der Umsetzung steht wie immer in [Kapitel 14](14-status.md), der Auftrag an Astra in [Runde 12](presentation/auftrag-astra.md).

## Leitgedanke

Die Kreatur ist das Alleinstellungsmerkmal. Man soll sie kennen wie ein Haustier: mit Lieblingsstein, Lieblingsnachbar und schlechter Laune beim Baden. Die Welt erinnert sich an das, was geschah, und erzählt es übertrieben weiter. Jede neue Funktion wird daran gemessen, ob daraus Bindung, eine Geschichte oder ein Lacher entsteht.

## Bestand

| Wunsch | Schon da | Es fehlt |
|---|---|---|
| Persönlichkeit | 32 Gene, davon neun für das Wesen; Bedürfnisse, Stimmungen, Vorlieben je Art, Lernen aus Lob, Strafe, Zusehen und eigener Erfahrung; jede Entscheidung nennt ihre Gründe (`mind.gd`) | Lieblinge, Ängste, Gewohnheiten, Schabernack, Stolz, Eifersucht als Eigenschaft eines einzelnen Tiers |
| Erinnerungen | Erlebnisse mit Ort und Gefühl, daraus Zu- und Abneigung gegen Orte | Erinnerung an Personen, Dinge und andere Kreaturen; Anzeige für den Spieler |
| Lebenslauf | Ei, Brut, Kindheit, Jugend, Reife, Wachstum nach Erbgut, Balz, Mutter und Vater | Alter, Fürsorge der Eltern, Lernen von Eltern, Geschwister, Stammbaum |
| Körper und Geist | Muskeln, Leibesfülle, Pflegeplan, Kost, vier Zauberkünste | Ausdauer, Geschick, Selbstvertrauen |
| Gebäude | zehn Stätten für die Kreatur, eine Stufe, eine Gestalt | acht Gebäude mit Ausbaustufen, Gestalt je Gesinnung, Personal |
| Völker | zwei Völker mit Bau, Tracht, Namen, Vorlieben; Geweiheule | Musik, Feste, Aberglaube, Küche, eigene Bauten, Vermischung |
| Geschichten | zwölf Begebenheiten, Gerüchte und Legenden im nativen Teil | gemeinsames Gedächtnis der Welt, Denkmäler, Feiertage, Kreaturenchronik |
| Prüfung | 31 Testreihen, Netztest, Leistungsmessung, alte Spielstände | Prüfung bei jedem Push, Langzeitlauf, echte Internetprobe, Linux |

## Aus zehn Stätten werden acht Gebäude

Die Schlüssel bestehender Bauten bleiben, damit alte Spielstände laden. Zusammengelegte Bauten sind nicht mehr baubar, stehen und wirken in alten Welten aber weiter.

| Gebäude | Schlüssel | Geht darin auf | Stufe 1 | Stufe 2 | Stufe 3 |
|---|---|---|---|---|---|
| Kreaturenheim | `den` | Schlafplatz | Schlafen, Schatzecke | Dach gegen Regen, Besuch | großes Lager, Wache über das Heim |
| Trainingsgelände | `training` | Trainingsplatz | Steine und Stämme | Parcours, Zielwurf | Klettern, Balancieren, Zugschlitten |
| Kreaturenarena | `arena` | Arena | Vorführung, Wettbewerbe | Turniere | Ruhmeshalle, Gegner anderer Götter |
| Kreaturenakademie | `beastschool` | Kreaturenschule, Wunderarena (`spellyard`) | Beobachten, Handwerk | Wunderschule | Rätsel, Bibliothek |
| Versorgungshof | `feeder` | Futterstätte | Krippe | Küche, Lieblingsspeise | Vorrat, Jungtierkost |
| Lebensheiligtum | `beastbath` | Heilbad | Baden, Pflegen | Heilung von Krankheit und Wunden | Ruhebereich gegen Stress |
| Genomheiligtum | `geneshrine` | Genomheiligtum, Nest (`breeding`) | Nest, Eier | Erbgut, Stammbaum | Kinderstube, Partnersuche |
| Kreaturengarten | `playground` | Spielplatz | Spielzeug | Wasser und Versteck | Treffpunkt mit Bewohnern und Tieren |

**Wie eine Stufe entsteht:** Der Spieler oder das Dorf bestellt den Ausbau. Bewohner bringen Holz und Stein und setzen die neuen Teile einzeln, wie bei jedem Bau. Jede Stufe besteht aus eigenen Bauteilen, die brechen, brennen und geflickt werden können. Fällt die Hälfte einer Stufe aus, ruht ihre Wirkung, die darunter bleibt.

**Wo es steht:** `works.json` nennt Bedarf und Wirkung je Stufe, `stages.json` die Teile und ihre Plätze. Ein Teil namens `x` erscheint bei gütigen Göttern als `x_light`, bei schrecklichen als `x_dark`, sofern es das Modell gibt.

## Stand

Schritte 1 bis 7 sind umgesetzt und geprüft, bei 6 und 7 fehlen noch Astras Bilder und Klänge. Alles Weitere steht aus.

- **Wesen:** fertig (`life/soul.gd`, Test `soul`). Dreizehn Gesten je Art und Gedankenzeichen stammen aus Astras Runde 10.
- **Gebäude:** alle acht mit drei Stufen, Bestellung, Bau durch Bewohner, Schaden je Stufe, Wettkämpfen und Ruhmeshalle (Tests `stages`, `works`). Jede Stufe hat eigene Bauteile in drei Gestalten (Runde 10), Pfleger füttern, bürsten und fliehen. Rätsel sind noch schlicht.
- **Chroniken:** Weltgeschichte, Sagen, Denkmäler, Feiertage und Lebensläufe (Test `chronicle`), dazu das Buch der Erinnerung als sechste Station im Göttersaal (Taste I). 33 Tuschebilder und ein Fries begleiten sie. Musik, Tanz und Schutzzeichen unterscheiden sich je Volk im Bild. Denkmäler aus Astras einzelnen Sockeln und Statuen fehlen noch.
- **Generationen:** Lebensalter, Fürsorge, Partnerwahl, Erschöpfung, Abschied, Nachfolge und Stammbaum (Test `kin`). Familiengesten, Kinder- und Altersgestalt, Abschied und Gedenkbäume kamen mit Astras Runde 11.
- **Völker:** neues Modul `customs`, Inhalt je Volk in `settlement/folks.json` (Test `customs`). Siehe [Sitten der Völker](#sitten-der-völker).
- **Situationskomik:** neues Modul `mishaps`, Inhalt in `mishaps/mishaps.json` (Tests `mishaps`, `mishaps_hour`). Siehe [Kleine Vorfälle](#kleine-vorfälle).

### Sitten der Völker

| | Talvolk | Nebelvolk |
|---|---|---|
| Küche | sechs Gerichte, Lieblingsessen Brot | sechs Gerichte, Lieblingsessen Nebelsuppe |
| Zeichen | Nebel, Donner, Blitz und Wolfsgeheul machen Angst; Sonne, Regenbogen und eine standfeste Braut bringen Glück | Nebel und Wolfsgeheul sind ein Gruß; Sonne, Regenbogen, Donner und eine Hochzeit ohne Tränen sind verdächtig |
| Feste | Maitanz (Wunsch: Sonne), Erntetanz (Essen vom Gott) | Lichternacht (Nebel), Eulenrat (zwei Minuten Stille) |
| Eigener Bau | Tanzlinde: Feste wirken anderthalbfach, Tanz auf Zuruf | Eulenwarte: Schutz, und die Eule beantwortet nachts eine Frage |

- **Küche:** Mittags kocht das Dorf, was es am längsten nicht gab und wofür es Feld, Bau oder Jahreszeit hat. Abwechslung hebt die Laune, dreimal dasselbe drückt sie. Die Karte am Lager nennt das Gericht und den Bau, der ein neues brächte.
- **Aberglaube:** Ein schlechtes Zeichen macht unruhig, bis es verblasst oder der Gott etwas Gutes tut. Trifft es ein, glaubt das Dorf beim nächsten Mal fester daran.
- **Feste:** einmal im Jahr zur festen Stunde. Ein erfüllter Wunsch bringt Laune, Liebe, Kraft und in fremden Dörfern Glauben; Nebel zur Lichternacht ist der kürzeste Weg zum Nebelvolk, erschreckt aber das Talvolk. Hat das Wetter von selbst mitgespielt, zählt der Wunsch halb.
- **Vermischung:** Stammen 15 von 100 Leuten eines Dorfs aus dem anderen Volk, übernimmt es dessen Sitten für immer und darf dessen Bau errichten.
- **Offen:** alle Zahlen sind geschätzt und brauchen einen Spieltest. Bis Astras Runde 12 fertig ist, stehen Maibaum und Fernrohr an der Stelle der neuen Bauten, und es tanzt die vorhandene Festgruppe.

### Kleine Vorfälle

Jemand tut etwas, dabei bleibt ein Ding liegen, ein anderer sieht es und versteht es falsch. Niemand spielt einen fertigen Sketch: Das Spiel setzt jeden Vorfall neu zusammen.

| Baustein | Anzahl | Beispiele |
|---|---|---|
| Tat | 38 | im Stehen eingeschlafen, gegen ein Fass gelaufen, nach einem Fest liegen geblieben |
| Ding | 28 | Eimer, Horn, Heuballen, Amboss; alle lassen sich greifen |
| Zeuge | 15 Arten | fromm, ängstlich, mürrisch, Kind; bestimmt, welcher Irrtum naheliegt |
| Irrtum | 33 | Orakel, Steuer, Ausstand, Großvater ist zurück, Wahl eines Heuballens |

- **Anlass:** Ereignisse der Welt gehen vor (Feste, Streit, Wölfe, Wunder, ein Griff der Hand, Streiche der Kreatur). Kommt keiner, genügt der Alltag.
- **Ablauf:** Bis zu zwölf Leute kommen dazu, stehen im Kreis, stehen Schlange oder rennen im Kreis. Ein Band am unteren Rand erzählt, was war und was sie glauben, sobald die Kamera nah genug ist.
- **Der Gott entscheidet:** Ein Zeichen in der Nähe (Wunder, Gabe, Wurf), und der Irrtum gilt. Nimmt er das Ding weg, glauben sie etwas Drittes. Tut er nichts, klärt es sich nach anderthalb Minuten auf.
- **Folgen:** klein und je Irrtum verschieden: etwas Laune, Glaube, Vorräte, Mut, Wetter, sogar eine Hochzeit. Bestätigte Irrtümer hält das Dorf für wahr; sie stehen auf den Karten der Gebäude, in der Chronik und als Beiname auf der Karte des Bewohners.
- **Keine Wiederholung:** Tat, Irrtum und Ding ruhen nach jedem Einsatz eine Spielstunde. Passt nichts Unverbrauchtes, bleibt es still. Der Test spielt 36000 echte Takte.
- **Ort:** nur auf entdecktem Land und nah am Dorf. Weltregel „Missverständnisse“ schaltet sie ab.
- **Offen:** Häufigkeit (rund neun Vorfälle je Spielstunde, also alle fünf bis acht Minuten) und Folgen sind geschätzt. Ob die Texte beim zehnten Mal noch lustig sind, muss ein Mensch sagen. Bitten an Astra für die nächste Runde: [Vormerkung](presentation/vormerkung-astra-13.md).

## Reihenfolge

| Schritt | Inhalt | Fertig, wenn |
|---|---|---|
| 1 | Laufende Liste: Aufgaben nacheinander, Göttersaal, Solo-Kampagne | ein neuer Spieler kommt ohne Hilfe durch das erste Kapitel |
| 2 | **Wesen:** Lieblinge, Ängste, Eigenheiten, Schätze, Erinnerungen an Personen und Dinge; Seite „Kreatur“ im Göttersaal mit Gedanken in ganzen Sätzen | zwei Tiere derselben Art verhalten sich im Test messbar verschieden, und der Spieler kann sagen, warum |
| 3 | **Acht Gebäude** mit Stufen, Bestellung, Reparatur und eigenständiger Nutzung | jede Stufe ist gebaut, benutzt, zerstört, geflickt, gespeichert und im Netz geprüft |
| 4 | **Lebende Chroniken:** Ereignisse der Welt, Legenden mit Ausschmückung, Denkmäler, Feiertage; Lebenslauf jeder Kreatur | eine Rettung wird Jahre später gefeiert, und das Buch erzählt beide Fassungen |
| 5 | **Generationen:** Alter, Eltern und Junge, Geschwister, Stammbaum, Partnerwahl nach Sympathie | drei Generationen laufen im Test durch |
| 6 | **Völker:** Feste, Musik, Aberglaube, Küche und je ein eigener Bau, alles in `folks.json` | ein Volk ist mit geschlossenen Augen und im Spielverlauf zu erkennen |
| 7 | **Situationskomik:** Baukasten für kleine Vorfälle aus Tat, Zeuge, Ding und Missverständnis | in einer Stunde Spiel wiederholt sich kein Vorfall |
| 8 | **Wettbewerbe** in der Arena, auch gegen andere Spieler ohne Kampfregel | Turnier im Netztest |
| 9 | **Prüfung:** Tests bei jedem Push, Langzeitlauf, Linux-Server, Verzögerungen im Netz | Bericht liegt neben Kapitel 17 |

Schritt 2 geht den Gebäuden voraus: Ein Heim ohne Schätze und ein Bad ohne Vorliebe wären nur weitere Häuser.

## Grundsätze für die Umsetzung

- **Keine Tabellen für den Spieler.** Wesen und Gründe erscheinen als kurze Sätze und Bilder. Zahlen bleiben im Entwicklerwerkzeug.
- **Natürliches Leben zählt als Übung.** Wer im Wald Bäume schleppt, braucht kein Trainingsgelände. Die Gebäude machen es leichter und schöner.
- **Eigensinn hat Gründe.** Eine Weigerung nennt immer den Anlass: Angst vor Wasser, beleidigt, müde.
- **Kein Witz zweimal kurz hintereinander.** Jeder Vorfall hat eine Ruhezeit, die Welt merkt sie sich.
- **Alles gespeichert, alles im Netz.** Neue Felder sind freiwillig; fehlt eines, gilt der alte Wert.

## Entscheidung des Projektgründers

**Sterblichkeit der eigenen Kreatur.** Entschieden am 28. Dezember 2026: Weltregel mit drei Stufen, wählbar unter „Neue Welt“. „Unsterblich“ (sie altert, stirbt aber nie, Voreinstellung), „Erschöpfung“ (tödliche Wunden kosten sie Tage im Heim) und „Vergänglich“ (sie stirbt im hohen Alter, ihre Linie lebt weiter). Einzelheiten stehen in E-74 bis E-78.
