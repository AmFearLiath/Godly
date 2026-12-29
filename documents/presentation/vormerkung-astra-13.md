# Vormerkung für Astra, Runde 13: Kleine Vorfälle

Stand 28. Dezember 2026. **Das ist noch kein Auftrag.** [Runde 12](auftrag-astra.md) gilt unverändert und geht vor. Hier steht, was die Situationskomik aus [Kapitel 20](../20-living-world.md#kleine-vorfälle) danach an Bildern, Bewegungen und Klängen braucht.

## Worum es geht

Jemand lässt einen Eimer liegen, ein anderer hält ihn für ein Orakel, zehn Leute kommen dazu. Das Modul `mishaps` setzt solche Szenen aus Bausteinen zusammen. Zurzeit nutzt es nur Vorhandenes: Festrequisiten, Standposen und die Zeichen der Hinweise. Der Witz steckt deshalb fast ganz im Text. Er soll auch ohne Lesen zu sehen sein.

Bis eine Datei da ist, bleibt der jetzige Ersatz. Die Dateinamen vereinbaren wir mit dem Auftrag.

## 1 · Bewegungen der Leute

Das wirkt am stärksten, denn die Zuschauer stehen heute nur herum.

| Bewegung | Wofür | Wichtig |
|---|---|---|
| Staunen | Orakel, heilige Sache, Kunst | Kopf schräg, ein Schritt zurück, kurz innehalten; als Schleife |
| Anstehen | die Schlange | Gewicht verlagern, über die Schulter des Vordermanns schauen; als Schleife |
| Verhör | Verdacht auf Spione und Diebe | mit dem Finger auf das Ding zeigen, Hände in die Hüften |
| Verlegen | wer den Vorfall ausgelöst hat | Hand am Nacken, Blick zur Seite |
| Hut ziehen | heilige Sache, Großvater | einmalig, auch ohne Hut lesbar |
| Achselzucken | das Missverständnis klärt sich | einmalig, für die ganze Runde |

## 2 · Zeichen über den Köpfen

Vier kleine Zeichen im Stil der Gedankenzeichen der Kreatur: Frage, Einfall, Verdacht, Ehrfurcht. Aus 25 m Entfernung noch zu unterscheiden.

## 3 · Dinge

28 Dinge gibt es, alle aus vorhandenen Modellen. Diese verschwinden im hohen Gras oder liegen flach und stehen deshalb vergrößert oder aufgestellt da: Blumenkranz, Horn, Fiedel, Trommel, Maske, Eimer. Gebraucht werden Fassungen mit eigenem Stand, etwa 0,8 bis 1,2 m hoch, die man greifen und werfen kann. Schön wären drei neue Dinge, die von sich aus komisch sind: ein einzelner Stiefel, ein Nachttopf, ein sehr großer Kürbis.

Für bestätigte Irrtümer: ein kleiner Kranz aus Kerzen und Blumen, der um jedes Ding passt (innen 1,4 m), hell und dunkel.

## 4 · Klänge

Kurz, ohne verständliche Sprache: Raunen einer kleinen Menge (Schleife), gemeinsames „Oh“, verlegenes Räuspern, Kichern, ein Tusch, der danebengeht. Dazu ein leiser Ton, wenn ein Vorfall beginnt.

## 5 · Ein Bild für die Chronik

Tusche wie die übrigen: eine Runde Leute, andächtig um einen Eimer. Eines genügt für alle Vorfälle, Regel `mishap`.

## 6 · Wiederaufbau durch den Gott

Trümmer heben ab und fliegen an ihren alten Platz zurück (Modul `mending`). Zurzeit leihen sie sich Bretterklang und Funken. Gebraucht werden: ein Schweif für das fliegende Teil, hell und dunkel; ein Einrasten je Stoff (Holz, Stein, Dach), das sich in der Tonhöhe steigern lässt; ein Schlussakkord mit kurzem Leuchten, wenn das Haus steht; ein erleichtertes „Ah“ der Umstehenden. Zeichen für Karte und Menü: ein Haus aus Splittern.

Ansehen: `sh tools/bild.sh ablauf probe plan="play,look:heim:30,cmd:mend hit 400,wait:2,on:ruine,wait:1,key:U,wait:1,shot"`. Aufhänger ist das Ereignis `mended`.

## Ansehen

- Im Spiel F10, Seite „Missverständnisse“, oder in der Konsole `mishap queue - 0 barrel` (Irrtum, Tat, Dorf, Ding; `-` steht für „egal“), danach `mishap true`, `clear` oder `taken`.
- Als Foto: `sh tools/bild.sh ablauf probe plan="play,mishap:queue - 0 barrel:18:26,shot"`.
- Aufhänger für Effekte und Klänge ist das Ereignis `mishap` mit `step` (`start`, `true`, `clear`, `taken`), `twist`, `thing` und `pos`.
