'use strict';

/*
 * Beispiel-Demo des Tutorials: Bubblesort zum Durchlaufen wie im Debugger.
 * Zeigt den Schritt-Debugger ctx.stepper aus js/demo.js - links die Zahlen als
 * Balken, rechts der Pseudocode mit der hervorgehobenen aktuellen Zeile.
 * Option des ```demo-Blocks: values (Zahlen, durch Leerzeichen getrennt).
 */
SiteDemo.register('sortieren', function (root, ctx) {
    var el = ctx.el;
    var start = String(ctx.options.values || '5 2 8 1 6').trim().split(/\s+/).map(Number);
    var S = {};
    var bars = el('div', { style: { display: 'flex', 'align-items': 'flex-end', gap: '6px', height: '120px', margin: '0 0 0.8em' } });

    function* program() {
        S = { a: start.slice(), i: -1, j: -1 };
        for (S.i = S.a.length - 1; S.i > 0; S.i--) {
            yield { line: 1 };
            for (S.j = 0; S.j < S.i; S.j++) {
                yield { line: 2 };
                yield { line: 3 };
                if (S.a[S.j] > S.a[S.j + 1]) {
                    yield { line: 4 };
                    var h = S.a[S.j]; S.a[S.j] = S.a[S.j + 1]; S.a[S.j + 1] = h;
                }
            }
        }
        S.i = S.j = -1;
    }

    function draw() {
        var max = Math.max.apply(null, S.a);
        bars.textContent = '';
        S.a.forEach(function (v, k) {
            var active = k === S.j || k === S.j + 1;
            bars.appendChild(el('div', { style: {
                width: '2.2em', height: (20 + 100 * v / max) + 'px', 'text-align': 'center', color: 'var(--color-on-primary)',
                'border-radius': '4px 4px 0 0', background: active && S.j >= 0 ? 'var(--color-warm)' : 'var(--color-primary)'
            } }, v));
        });
    }

    var stepper = ctx.stepper({
        lines: [
            { de: 'für i := n−1 bis 1:                  // hinter i ist schon sortiert', en: 'for i := n−1 down to 1:              // sorted behind i' },
            { de: '  für j := 0 bis i−1:', en: '  for j := 0 to i−1:' },
            { de: '    wenn a[j] > a[j+1]:', en: '    if a[j] > a[j+1]:' },
            { de: '      vertausche a[j] und a[j+1]', en: '      swap a[j] and a[j+1]' }
        ],
        program: program,
        onStep: draw
    });
    root.appendChild(bars);
    root.appendChild(stepper.element);
});
