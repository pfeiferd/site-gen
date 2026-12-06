title=Interactive Demos
navorder=11
~~~~~~

# Interactive Demos

[TOC]

_Small simulations and visualizations that run as JavaScript right on the page – for example an algorithm to step through as in a debugger._

## Adding a demo

A demo is written as a code block with the language `demo`. The header lines `key: value` configure it; `src` names the script:

````
```demo
src: sortieren.js
title: Bubble sort step by step
values: 5 2 8 1 6
```
````

The result:

```demo
src: sortieren.js
title: Bubble sort step by step
values: 5 2 8 1 6
```

| Header line | Meaning |
|------|---------|
| `src: name.js` | script of the demo from a `demos` folder (see below) |
| `name: xyz` | name under which the script registers (default: file name without `.js`) |
| `title: …` | heading above the demo |
| `height: 420` | minimum height of the area in pixels |
| anything else | settings of the demo – the script receives them as `ctx.options` |

## Where does the script go?

Scripts live in `demos` folders and follow the same cascade as the images:

1. `content/demos/` – for all lectures,
2. `content/<lecture>/common/demos/` – for all languages of a lecture,
3. `content/<lecture>/<language>/demos/` – for one language only.

A script of the same name further down the list wins. Level 2 is usually the right one: one script for both languages, which picks its texts with `ctx.t('deutsch', 'english')`.

## Writing a script

The script registers under its name and receives the empty area `root` and the helpers `ctx`:

```javascript
SiteDemo.register('counter', function (root, ctx) {
    var n = ctx.num('start', 0);
    var display = ctx.el('strong', null, n);
    root.appendChild(ctx.button(ctx.t('Weiter', 'Next'), function () {
        display.textContent = ++n;
    }));
    root.appendChild(ctx.el('span', null, ' ', display));
});
```

| Helper | Purpose |
|------|---------|
| `ctx.options`, `ctx.num(key, fallback)` | header lines of the block as text or as a number |
| `ctx.t(de, en)`, `ctx.lang()`, `ctx.onLang(fn)` | text for the current language; `fn` runs on a language switch |
| `ctx.el(tag, attrs, …children)` | build an HTML element (`class`, `text`, `style`, `onclick` …) |
| `ctx.svg(tag, attrs, …children)` | the same for SVG graphics |
| `ctx.fmt(x, digits)` | number in the notation of the language (`0,75` or `0.75`) |
| `ctx.button(text, fn)` | button in the style of the page |
| `ctx.stepper({…})` | step debugger for pseudocode (next section) |

Colours are best taken from the CSS variables of the page (`var(--color-primary)`, `var(--color-text)`, `var(--color-surface)` …) – then the demo also fits the dark mode.

## The step debugger

`ctx.stepper` shows a listing with the current line highlighted and the buttons Step into, Step over, Play and Reset. The program behind it is a generator function that pauses with `yield` **before** every line:

```javascript
var stepper = ctx.stepper({
    lines: ['for i := 1 to 3:', '  sum := sum + i   // comment'],
    program: function* () {
        sum = 0;
        for (var i = 1; i <= 3; i++) {
            yield { line: 1 };
            yield { line: 2 };
            sum += i;
        }
    },
    onStep: draw             // after every stop: redraw the state
});
root.appendChild(stepper.element);
```

- `line` is the line that will be executed next (starting at 1).
- `depth` is the call depth (0 = main program, 1 = inside a procedure). Step over runs across deeper stops.
- `mark` names special stops; `runTo: {mark: 'round', label: {de: 'Ganze Runde', en: 'Whole round'}}` adds a button of its own for them.
- Lines may also be `{de: '…', en: '…'}`.

## Small demos right in the block

Without `src`, the rest of the block is the body of `function (root, ctx) { … }`:

````
```demo
title: Die

var out = ctx.el('strong', null, '–');
root.appendChild(ctx.button(ctx.t('Würfeln', 'Roll'), function () {
    out.textContent = 1 + Math.floor(Math.random() * 6);
}));
root.appendChild(ctx.el('span', null, ' ', out));
```
````

```demo
title: Die

var out = ctx.el('strong', null, '–');
root.appendChild(ctx.button(ctx.t('Würfeln', 'Roll'), function () {
    out.textContent = 1 + Math.floor(Math.random() * 6);
}));
root.appendChild(ctx.el('span', null, ' ', out));
```

For anything longer than a few lines a file of its own is easier to keep in order.
