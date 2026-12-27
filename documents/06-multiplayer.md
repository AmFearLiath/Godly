# 06 · Solo, Multiplayer, Pantheon und Server

## Modusübersicht
- **Solo:** Offlinefähig, vollständige Kampagne, Sandbox, eigene lokale Saves, KI-Götter.
- **Koop:** Mehrere Götter auf gemeinsamer Karte; gemeinsame oder getrennte Zivilisationen mit frei konfigurierbaren Rechten, gemeinsames Bauen, Kreaturenabenteuer und koordinierte Wunder.
- **Rivalität/PvP:** Rivalisierende Völker, Götterkriege, diplomatische Konflikte, Glaubens- und Wirtschaftswettbewerbe, Kreaturenwettkämpfe.
- **Pantheon (Vision/optional):** Gemeinschaftlicher, sicherer Treffpunkt für Götter/Kreaturen mit Handel, Veranstaltungen, Missionen, Begegnungen und Zuchtoptionen.

## Host- und Serverkonzept
Autoritative Dedicated Server für Windows und Linux, Host-/Join-Option für private Welten, Passwort/Einladungen, Serverbrowser und direkte IP:Port-Verbindung. SysCore-Integration ggf. später als **separate, optionale** App; das Spiel funktioniert unabhängig von SysCore. Serverkonfiguration für Spielregeln, Kreaturenzucht, PvP, Schaden, Rollen/Rechte, Weltpersistenz, Pausen-/Zeitmodell und Mods.

## Netzwerksimulation
Server autorisiert Weltzustand, Genetik, Inventare, Wunderwirkungen, Bauten und wichtige Kreaturenaktionen. Deterministische oder reproduzierbare KI-Zustände wo nötig; Interest Management, LOD und kompakte Snapshots. Client-Prediction bei Handaktionen mit korrekter Reconciliation; geringe gefühlte Latenz, keine divergierenden Weltstände.

## Persistenz
Individuelle Kreaturen-IDs und signierte/validierte Genom- und Stammbäume bei Online-Welten. Save-/Load-/Backupstrategie, Migration bei Versionswechsel, Crash-Recovery und Schutz gegen Duplikate. Definierte Regeln für Gastspieler, Besitz von Städten/Kreaturen, Offlinephasen und Welttransfer; keine eigenmächtige Zerstörung fremder Schöpfungen ohne konfigurierbare Berechtigung.

## Kreaturen und Begegnungen
Kreaturen können sich im Koop begegnen, voneinander lernen, spielen, kämpfen und Beziehungen ausbilden. Gezielte Fortpflanzung nur mit Zustimmung beider Besitzer und klarer Nachzuchtregel. Keine erzwungenen genetischen Änderungen, keine Pay-to-win-Zucht.

## PvP-Fairness
Konfigurierbare Schutzfenster, Angriffserlaubnis, Wiederaufbau, Rückzug, Schutz unerfahrener Spieler, Kreaturenlevel-/Genom-Balancing. Server entscheiden über Verluste, Zerstörung und Trainingseinfluss; Regeln vor Spielbeitritt transparent.

## Sicherheit
Berechtigungen serverseitig, Rate-Limits, Input-Validierung, Cheat-/Manipulationsschutz, Moderation und Meldefunktionen bei öffentlichen Hubs. Keine verpflichtenden Cloudfeatures für reine Solo- und LAN-/Self-hosted-Nutzung, sofern technisch möglich. Personen- und Chatdaten minimieren.
