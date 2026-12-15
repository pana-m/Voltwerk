# Voltwerk

Voltwerk ist eine eigenständige deutschsprachige SwiftUI-App für iPhone und iPad ab iOS bzw. iPadOS 17. Die App funktioniert offline. Fortschritt, Lesezeichen und eigene Schaltungen bleiben lokal. Nur die Links zu Fachquellen öffnen externe Seiten.

## Lernen am Auftrag

Öffne eine Kundenmeldung, wähle deine Vermutung und überprüfe sie im Modell. Für den ersten Pumpenauftrag vergleichst du das Typenschild mit der Drehfelddrehzahl und veränderst den Schlupf. Am Ende überträgst du den Zusammenhang auf neue Messwerte.

Im Labor verbindest du zwei Klemmen durch Antippen. Dasselbe Paar entfernt eine Leitung. Die Prüfung kontrolliert die Funktion bei allen Schalterstellungen und nennt bei einem Fehler die erste abweichende Kombination. Das 3D-Modell lässt sich drehen, zerlegen und über einzelne Bauteile erkunden.

## Umfang

14 Praxisaufträge, 82 Kurzlektionen, 28 einstellbare Modelle, ein dreidimensionaler Motor und acht Verdrahtungsübungen sind enthalten. Im Lexikon stehen 76 eigene Einträge einschließlich 26 vereinfachter Schaltzeichen neben den Lektionen. Die Rechenwerkstatt erzeugt Varianten aus zwölf Aufgabentypen.

Der Schwerpunkt liegt auf den 13 Lernfeldern der Fachrichtung Energie- und Gebäudetechnik nach dem [NRW-Bildungsplan](https://www.qua-lis.nrw.de/system/files/media/document/file/elektroniker.pdf). WiSo und weitere Berufsschulfächer ergänzen die Fachthemen in Auswahl. Die [Ausbildungsverordnung](https://www.gesetze-im-internet.de/elekausbv_2021/) beschreibt die Gesellenprüfung. Das Training verwendet selbst erstellte Aufgaben.

Alle Schaltungen, Zeichen und Rechenmodelle sind didaktisch vereinfacht. Sie ersetzen weder Normtexte und Schutzkonzepte noch fachgerechte Prüfungen. Arbeiten an realen Anlagen gehören in die verantwortete Ausbildung unter Leitung und Aufsicht einer Elektrofachkraft.

## Bauen und installieren

Öffne Voltwerk.xcodeproj mit Xcode 16 oder neuer. Wähle das Scheme Voltwerk und zum Ausprobieren einen iPhone- oder iPad-Simulator. Für ein eigenes Gerät wählst du unter Signing & Capabilities dein Team und bei Bedarf eine eindeutige Bundle-ID. Xcode richtet die Entwicklungssignierung ein. [Apple erklärt die Geräteverteilung](https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices).

Unter [Releases](https://github.com/pana-m/Voltwerk/releases) liegt die ARM64-IPA für eine eigene Signierung. Die technische Signatur des Builds enthält kein persönliches Apple-Zertifikat und kein Bereitstellungsprofil. Die Datei ist daher nicht durch einfaches Antippen auf einem regulären iPhone oder iPad installierbar.

## Prüfungen

Der macOS-Workflow kompiliert zuerst die Rechen- und Schaltungslogik mit Checks/main.swift und prüft Datenbezüge, richtige und fehlerhafte Netze, zulässige Zielwerte und ausgewählte Referenzergebnisse. Danach erzeugt er die IPA, prüft die Architektur und startet einen zusätzlichen Simulator-Build auf iPhone und iPad. Im Workflow liegen Simulatorbilder als separates Artefakt.
