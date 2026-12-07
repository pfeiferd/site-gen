title=Klausurrelevanz
navorder=12
~~~~~~

# Klausurrelevanz
<!-- sid: tut001 -->

[TOC]

_Abschnitte, Kapitel oder ganze Seiten als „nicht klausurrelevant“ kennzeichnen – mit Haken im Browser, stabil gegen Umsortieren und Umbenennen._

## Drei Zustände
<!-- sid: tut002 -->

Jede Seite einer Vorlesung – also jeder Eintrag im Seitenmenü – steht in einem von zwei Grundzuständen:

- **Keine Info** (die Vorgabe): Die Seite sagt nichts zur Klausurrelevanz. Lesende sehen dort weder Leiste noch Kennzeichnung.
- **Mit Angaben:** Sobald Du auf der Seite den ersten Haken entfernst, gilt dort: alles ist **klausurrelevant**, außer dem, was als **nicht klausurrelevant** abgehakt ist.

Diese Seite hat Angaben, und im Tutorial ist die Anzeige eingeschaltet. Deshalb siehst Du hier:

- **An jeder Überschrift ein Zeichen:** grüner Haken für „klausurrelevant“, rotes Kreuz für „nicht klausurrelevant“. Die Überschrift eines nicht relevanten Abschnitts ist außerdem gedämpft gefärbt – wie „[Ein Abschnitt zum Ausprobieren](#ein-abschnitt-zum-ausprobieren)“ weiter unten –, ebenso sein Eintrag im Inhaltsverzeichnis. Dort stehen dieselben Zeichen hinter den Einträgen. Der Inhalt selbst bleibt unverändert.
- **Im Seitenmenü links:** Eine Seite mit Angaben trägt den grünen Haken, sobald dort auch nur ein Abschnitt klausurrelevant ist. Ist auf der Seite nichts relevant, ist ihr Eintrag gedämpft gefärbt. Seiten ohne Angaben bleiben unverändert.
- **In der Kopfzeile neben dem Sprachumschalter** den Schalter „Klausur“: Er blendet diese Kennzeichnung für die ganze Vorlesung ein oder aus. Die Inhalte selbst bleiben in jedem Fall vollständig zu sehen. Die Einstellung wandert beim Weiterklicken mit (Parameter `exam` in der Adresse).
- Gibt es mehrere Fassungen, steht daneben die Auswahl der Fassung.

Auf einer Seite mit Angaben ist eine neue Folie von selbst relevant.

## Abhaken im Bearbeitungsmodus
<!-- sid: tut003 -->

Die Auswahl triffst Du nicht im Markdown, sondern im Browser:

    mvn package
    mvn exec:exec@exam-edit

Der zweite Befehl startet einen kleinen Server auf dem eigenen Rechner (<http://localhost:8088/>, anderer Port mit `-Dexam.port=…`). Er zeigt die gebaute Site, jede Überschrift sowie jeder Eintrag im Inhaltsverzeichnis hat ein Kästchen, und unter dem Seitentitel steht eine Leiste mit dem Zustand der Seite:

- **Haken entfernen** heißt „nicht klausurrelevant“. Die Änderung wird sofort gespeichert, und die Seite wird damit zu einer Seite mit Angaben.
- Ein **Kapitel** gilt mit allen seinen Abschnitten, die **Seitenüberschrift** für die ganze Seite. Hakst Du in einem abgehakten Kapitel einen Abschnitt wieder an, bleibt der Rest abgehakt.
- Ist auf einer Seite alles relevant, kennzeichnest Du sie mit dem Knopf **„Seite als vollständig klausurrelevant kennzeichnen“** – durch Abhaken allein ließe sich das nicht ausdrücken.
- **„Seite zurücksetzen“** stellt eine Seite wieder auf „keine Info“. **„Vorlesung zurücksetzen …“** löscht nach einer Rückfrage mit Schiebeschalter die Auswahl der ganzen Vorlesung (bei mehreren Fassungen wahlweise nur der gewählten).
- Im Seitenmenü zeigt ein Punkt, welche Seiten schon Angaben haben.
- Nach Änderungen an der Gliederung einer Seite die Site neu bauen, sonst passen Seite und Markdown nicht mehr zusammen (der Server meldet das).

## Was dabei gespeichert wird
<!-- sid: tut004 -->

**Im Markdown** bekommt eine Überschrift beim ersten Abhaken eine feste Kennung – eine Kommentarzeile direkt darunter, in allen Sprachfassungen der Seite dieselbe:

    ### Software
    <!-- sid: lxovli -->

Die Kennung bleibt bei der Überschrift, wenn Du Folien umsortierst oder umbenennst. Sie muss nur mit umziehen, wenn Du eine Folie in eine andere Datei verschiebst.

**Im Ordner der Vorlesung** entsteht `exam.properties`. Eine Zeile mit `+` nennt eine Seite mit Angaben (über die Kennung ihrer ersten Überschrift), die übrigen Zeilen die nicht relevanten Abschnitte. Seite und Titel dahinter dienen nur dem Lesen:

    +k2m8qa=svm | Support Vector Machines (SVMs)
    lxovli=svm | Software

Beide Dateien gehören ins Repository. Sichtbar wird die Auswahl, wenn sie eingecheckt und die Anzeige eingeschaltet ist (siehe „[Anzeige einschalten](#anzeige-einschalten)“).

## Mehrere Fassungen
<!-- sid: tut005 -->

Braucht eine Vorlesung mehrere Fassungen – etwa für Bachelor und Master –, nennst Du sie in ihrer `meta.properties`:

    examVariants=Bachelor, Master
    examVariantLabels=BA, MA

Dann gibt es je Fassung eine Datei (`exam-bachelor.properties`, `exam-master.properties`), und in der Kopfzeile erscheint die Auswahl der Fassung – für Lesende wie im Bearbeitungsmodus. Die zweite Zeile ist freiwillig: Sie gibt Kurznamen für die Auswahl in der Kopfzeile an, damit diese wenig Platz braucht; der volle Name erscheint als Tooltip. Ohne `examVariants` bleibt es bei einer Fassung.

## Vorgabe umkehren
<!-- sid: tut006 -->

Soll eine Vorlesung auf **allen** Seiten als „mit Angaben“ gelten – also überall „klausurrelevant“, wo nichts abgehakt ist –, steht in ihrer `meta.properties`:

    examNoInfo=false

Die Vorgabe ist `examNoInfo=true`: Seiten ohne begonnene Auswahl sagen nichts.

## Anzeige einschalten
<!-- sid: tut008 -->

Lesende sehen die Auswahl erst, wenn die Anzeige eingeschaltet ist:

    examShow=true

In der `meta.properties` einer Vorlesung gilt das für diese Vorlesung, in `content/meta.properties` für die ganze Site (die Angabe der Vorlesung geht vor). Die Vorgabe ist `examShow=false`: Du kannst in Ruhe abhaken und einchecken, ohne dass etwas davon erscheint. Der Bearbeitungsmodus arbeitet unabhängig davon und weist in seiner Leiste darauf hin, solange die Anzeige aus ist; auch den Schalter „Klausur“ gibt es erst mit eingeschalteter Anzeige.

## Ein Abschnitt zum Ausprobieren
<!-- sid: tut007 -->

Dieser Abschnitt steht in der `exam.properties` des Tutorials und ist deshalb als nicht klausurrelevant gekennzeichnet. Schalte in der Kopfzeile „Klausur“ aus, und die Kennzeichnung verschwindet – der Abschnitt bleibt.
