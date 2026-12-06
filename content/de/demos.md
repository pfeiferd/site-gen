title=Interaktive Demos
navorder=11
~~~~~~

# Interaktive Demos

[TOC]

_Kleine Simulationen und Visualisierungen, die als JavaScript direkt auf der Seite laufen – etwa ein Algorithmus zum Durchlaufen wie im Debugger._

## Eine Demo einfügen

Eine Demo schreibst Du als Codeblock mit der Sprache `demo`. Die Kopfzeilen `schlüssel: wert` stellen sie ein; `src` nennt das Skript:

````
```demo
src: sortieren.js
title: Bubblesort Schritt für Schritt
values: 5 2 8 1 6
```
````

Das Ergebnis:

```demo
src: sortieren.js
title: Bubblesort Schritt für Schritt
values: 5 2 8 1 6
```

| Kopfzeile | Bedeutung |
|------|---------|
| `src: name.js` | Skript der Demo aus einem `demos`-Ordner (siehe unten) |
| `name: xyz` | Name, unter dem sich das Skript anmeldet (ohne Angabe: Dateiname ohne `.js`) |
| `title: …` | Überschrift über der Demo |
| `height: 420` | Mindesthöhe der Fläche in Pixeln |
| alles andere | Einstellungen der Demo – das Skript bekommt sie als `ctx.options` |

## Wohin mit dem Skript?

Skripte liegen in `demos`-Ordnern und folgen derselben Kaskade wie die Bilder:

1. `content/demos/` – für alle Vorlesungen,
2. `content/<vorlesung>/common/demos/` – für alle Sprachen einer Vorlesung,
3. `content/<vorlesung>/<sprache>/demos/` – nur für eine Sprache.

Ein gleichnamiges Skript weiter unten in der Liste gewinnt. Meist ist Ebene 2 die richtige: ein Skript für beide Sprachen, die Texte wählt es mit `ctx.t('deutsch', 'english')`.

## Ein Skript schreiben

Das Skript meldet sich unter seinem Namen an und bekommt die leere Fläche `root` sowie die Hilfen `ctx`:

```javascript
SiteDemo.register('zaehler', function (root, ctx) {
    var n = ctx.num('start', 0);
    var anzeige = ctx.el('strong', null, n);
    root.appendChild(ctx.button(ctx.t('Weiter', 'Next'), function () {
        anzeige.textContent = ++n;
    }));
    root.appendChild(ctx.el('span', null, ' ', anzeige));
});
```

| Hilfe | Zweck |
|------|---------|
| `ctx.options`, `ctx.num(key, vorgabe)` | Kopfzeilen des Blocks als Text bzw. als Zahl |
| `ctx.t(de, en)`, `ctx.lang()`, `ctx.onLang(fn)` | Text zur aktuellen Sprache; `fn` läuft beim Sprachwechsel |
| `ctx.el(tag, attrs, …kinder)` | HTML-Element bauen (`class`, `text`, `style`, `onclick` …) |
| `ctx.svg(tag, attrs, …kinder)` | dasselbe für SVG-Grafik |
| `ctx.fmt(x, stellen)` | Zahl in der Schreibweise der Sprache (`0,75` bzw. `0.75`) |
| `ctx.button(text, fn)` | Schaltfläche im Stil der Seite |
| `ctx.stepper({…})` | Schritt-Debugger für Pseudocode (nächster Abschnitt) |

Farben nimmst Du am besten aus den CSS-Variablen der Seite (`var(--color-primary)`, `var(--color-text)`, `var(--color-surface)` …) – dann passt die Demo auch im Nachtmodus.

## Der Schritt-Debugger

`ctx.stepper` zeigt ein Listing mit hervorgehobener aktueller Zeile und den Knöpfen Einzelschritt, Prozedurschritt, Abspielen und Zurücksetzen. Das Programm dazu ist eine Generatorfunktion, die **vor** jeder Zeile mit `yield` anhält:

```javascript
var stepper = ctx.stepper({
    lines: ['für i := 1 bis 3:', '  summe := summe + i   // Kommentar'],
    program: function* () {
        summe = 0;
        for (var i = 1; i <= 3; i++) {
            yield { line: 1 };
            yield { line: 2 };
            summe += i;
        }
    },
    onStep: zeichne          // nach jedem Halt: Zustand neu darstellen
});
root.appendChild(stepper.element);
```

- `line` ist die Zeile, die als Nächstes ausgeführt wird (ab 1).
- `depth` gibt die Aufruftiefe an (0 = Hauptprogramm, 1 = in einer Prozedur). Der Prozedurschritt läuft über tiefer liegende Halte hinweg.
- `mark` benennt besondere Haltepunkte; mit `runTo: {mark: 'runde', label: {de: 'Ganze Runde', en: 'Whole round'}}` gibt es dafür einen eigenen Knopf.
- Zeilen dürfen auch `{de: '…', en: '…'}` sein.

## Kleine Demos direkt im Block

Ohne `src` ist der Rest des Blocks der Rumpf von `function (root, ctx) { … }`:

````
```demo
title: Würfel

var out = ctx.el('strong', null, '–');
root.appendChild(ctx.button(ctx.t('Würfeln', 'Roll'), function () {
    out.textContent = 1 + Math.floor(Math.random() * 6);
}));
root.appendChild(ctx.el('span', null, ' ', out));
```
````

```demo
title: Würfel

var out = ctx.el('strong', null, '–');
root.appendChild(ctx.button(ctx.t('Würfeln', 'Roll'), function () {
    out.textContent = 1 + Math.floor(Math.random() * 6);
}));
root.appendChild(ctx.el('span', null, ' ', out));
```

Für alles, was länger als ein paar Zeilen ist, ist eine eigene Datei übersichtlicher.
