'use strict';

/*
 * Interaktive Demos (```demo-Block, HTML-Aufbau siehe templates/page.ftl).
 *
 * Eine Demo ist eine Funktion init(root, ctx): root ist die leere Flaeche
 * (<div class="demo-stage">), die sie bespielt. Sie kommt auf zwei Wegen hierher:
 *
 *   - aus einer Datei im demos/-Ordner (Kopfzeile "src: name.js"), die sich mit
 *       SiteDemo.register('name', function (root, ctx) { ... });
 *     anmeldet. Die Datei wird je Seite nur einmal geladen, auch wenn mehrere
 *     Bloecke sie benutzen;
 *   - als Rumpf direkt im Block - fuer kleine Demos ohne eigene Datei.
 *
 * ctx bringt mit, was fast jede Demo braucht:
 *
 *   ctx.options            Kopfzeilen des Blocks als Objekt ({w1: "2", ...}; immer Text)
 *   ctx.num(key, fallback) eine Option als Zahl (Komma oder Punkt)
 *   ctx.lang()             aktuelle Sprache der Oberflaeche ("de" | "en")
 *   ctx.t(de, en)          waehlt den Text zur aktuellen Sprache
 *   ctx.onLang(fn)         fn laeuft bei jedem Sprachwechsel (zum Neuzeichnen)
 *   ctx.el(tag, attrs, ...kinder)   HTML-Element bauen
 *   ctx.svg(tag, attrs, ...kinder)  SVG-Element bauen
 *   ctx.fmt(x, stellen)    Zahl kurz und in der Schreibweise der Sprache (0,75 | 0.75)
 *   ctx.button(text, fn)   Schaltflaeche im Stil der Seite
 *   ctx.stepper(spec)      Schritt-Debugger fuer Pseudocode, siehe unten
 *
 * attrs: "class", "text", "html", "style" (Text oder Objekt) und "on" + Ereignis
 * ({onclick: fn}) werden besonders behandelt, alles andere wird Attribut.
 * Kinder duerfen Knoten, Texte, Zahlen, Felder davon oder null sein.
 *
 * Schritt-Debugger: ctx.stepper({lines, program, onStep, runTo, labels})
 *
 *   lines     die Zeilen des Listings (Text; alles ab "//" wird als Kommentar
 *             abgesetzt). Statt Text geht {de: "...", en: "..."}.
 *   program   function* () {...} - das Programm, das "ausgefuehrt" wird. Vor jeder
 *             Zeile haelt es mit  yield {line: n, depth: d, mark: "..."}  an:
 *             n ist die (1-basierte) Zeile, die ALS NAECHSTES ausgefuehrt wird,
 *             d die Aufruftiefe (0 = Hauptprogramm, 1 = in einer Prozedur, ...),
 *             mark ein freier Name fuer besondere Haltepunkte.
 *   onStep    function (pos) - laeuft nach jedem Halt (pos wie oben, pos.done am
 *             Programmende); hier zeichnet die Demo ihren Zustand neu.
 *   runTo     {mark: "update", label: {de: "...", en: "..."}} - zusaetzlicher Knopf,
 *             der bis zum naechsten Haltepunkt mit dieser Marke laeuft (optional).
 *
 *   Ergebnis: {element, controls, listing, reset(), pause(), position()}.
 *   element enthaelt Knoepfe und Listing; controls/listing gibt es auch einzeln,
 *   falls die Demo sie selbst anordnen will. reset() startet program neu.
 *
 *   Knoepfe: Einzelschritt (in Prozeduren hinein), Prozedurschritt (ueber einen
 *   Aufruf hinweg), ggf. runTo, Abspielen/Pause, Zuruecksetzen. Die Beschriftungen
 *   kann eine Site ueber ihre UI-Strings (demo.step, demo.over, demo.play,
 *   demo.pause, demo.reset, demo.speed) ueberschreiben.
 */
(function () {
    var DEFAULTS = {
        de: {
            step: 'Einzelschritt', over: 'Prozedurschritt', play: 'Abspielen', pause: 'Pause',
            reset: 'Zurücksetzen', speed: 'Tempo',
            loadError: 'Die Demo konnte nicht geladen werden', runError: 'Fehler in der Demo'
        },
        en: {
            step: 'Step into', over: 'Step over', play: 'Play', pause: 'Pause',
            reset: 'Reset', speed: 'Speed',
            loadError: 'The demo could not be loaded', runError: 'Error in the demo'
        }
    };
    var SVG_NS = 'http://www.w3.org/2000/svg';

    function lang() {
        var l = document.documentElement.getAttribute('data-lang') || document.documentElement.getAttribute('lang') || 'de';
        return l.toLowerCase().indexOf('en') === 0 ? 'en' : 'de';
    }

    function ui(key) {
        var l = lang();
        var site = (window.I18N && window.I18N[l]) || {};
        return site['demo.' + key] || DEFAULTS[l][key];
    }

    function pick(v) {
        if (v && typeof v === 'object' && !v.nodeType) return v[lang()] != null ? v[lang()] : (v.de != null ? v.de : v.en);
        return v;
    }

    function append(node, kids) {
        kids.forEach(function (k) {
            if (k == null || k === false) return;
            if (Array.isArray(k)) append(node, k);
            else node.appendChild(k.nodeType ? k : document.createTextNode(String(k)));
        });
        return node;
    }

    function build(node, attrs, kids) {
        Object.keys(attrs || {}).forEach(function (k) {
            var v = attrs[k];
            if (v == null || v === false) return;
            if (k === 'text') node.textContent = v;
            else if (k === 'html') node.innerHTML = v;
            else if (k === 'style' && typeof v === 'object') Object.keys(v).forEach(function (p) { node.style.setProperty(p, v[p]); });
            else if (k.slice(0, 2) === 'on' && typeof v === 'function') node.addEventListener(k.slice(2), v);
            else node.setAttribute(k, v === true ? '' : v);
        });
        return append(node, kids);
    }

    function el(tag, attrs) {
        return build(document.createElement(tag), attrs, Array.prototype.slice.call(arguments, 2));
    }

    function svg(tag, attrs) {
        return build(document.createElementNS(SVG_NS, tag), attrs, Array.prototype.slice.call(arguments, 2));
    }

    function fmt(x, digits) {
        if (typeof x !== 'number' || !isFinite(x)) return String(x);
        var d = digits == null ? 3 : digits;
        var s = x.toFixed(d);
        if (s.indexOf('.') >= 0) s = s.replace(/0+$/, '').replace(/\.$/, '');
        if (s === '-0') s = '0';
        s = s.replace('-', '−');
        return lang() === 'de' ? s.replace('.', ',') : s;
    }

    function button(text, fn, cls) {
        return el('button', { type: 'button', 'class': 'demo-btn' + (cls ? ' ' + cls : ''), onclick: fn }, text);
    }

    /* ---------------------------------------------------------------
       Schritt-Debugger
       --------------------------------------------------------------- */
    function stepper(spec, langHooks) {
        var listing = el('ol', { 'class': 'demo-code-lines' });
        var rows = [];
        var gen = null, pos = null, timer = null;

        function renderLines() {
            listing.textContent = '';
            rows = spec.lines.map(function (line) {
                var text = String(pick(line));
                var cut = text.indexOf('//');
                var li = el('li', { 'class': 'demo-code-line' },
                    el('span', { 'class': 'demo-code-text' }, cut < 0 ? text : text.slice(0, cut)),
                    cut < 0 ? null : el('span', { 'class': 'demo-code-comment' }, text.slice(cut)));
                listing.appendChild(li);
                return li;
            });
            mark();
        }

        function mark() {
            rows.forEach(function (li, i) {
                var on = !!pos && !pos.done && pos.line === i + 1;
                li.classList.toggle('demo-code-current', on);
                if (on) li.setAttribute('aria-current', 'step'); else li.removeAttribute('aria-current');
            });
        }

        function advance() {
            if (!gen || (pos && pos.done)) return false;
            var r = gen.next();
            pos = r.done ? { done: true, depth: 0 } : r.value;
            if (pos.depth == null) pos.depth = 0;
            return !pos.done;
        }

        function show() {
            mark();
            var done = !!pos && pos.done;
            [bStep, bOver, bRun, bPlay].forEach(function (b) { if (b) b.disabled = done; });
            if (done) pause();
            if (spec.onStep) spec.onStep(pos);
        }

        function stepInto() { advance(); show(); }

        /* Bis zum naechsten Halt, der nicht tiefer liegt als der jetzige: ein
           Prozeduraufruf laeuft damit in einem Zug durch. */
        function stepOver() {
            var depth = pos ? pos.depth : 0;
            var guard = 0;
            while (advance() && pos.depth > depth && ++guard < 100000) { /* weiter */ }
            show();
        }

        function runToMark() {
            var guard = 0;
            while (advance() && pos.mark !== spec.runTo.mark && ++guard < 100000) { /* weiter */ }
            show();
        }

        function pause() {
            if (timer) { clearInterval(timer); timer = null; }
            if (bPlay) bPlay.textContent = ui('play');
        }

        function delay() { return [1200, 700, 350, 120, 30][Number(speed.value) - 1]; }

        function play() {
            if (timer) { pause(); return; }
            bPlay.textContent = ui('pause');
            timer = setInterval(stepInto, delay());
        }

        function reset() {
            pause();
            gen = spec.program();
            pos = null;
            advance();
            show();
        }

        var bStep = button('', function () { pause(); stepInto(); });
        var bOver = button('', function () { pause(); stepOver(); });
        var bRun = spec.runTo ? button('', function () { pause(); runToMark(); }) : null;
        var bPlay = button('', play);
        var bReset = button('', reset);
        var speed = el('input', { type: 'range', min: 1, max: 5, step: 1, value: 2, 'class': 'demo-speed',
            oninput: function () { if (timer) { clearInterval(timer); timer = setInterval(stepInto, delay()); } } });
        var speedLabel = el('span');
        var controls = el('div', { 'class': 'demo-controls' }, bStep, bOver, bRun, bPlay, bReset,
            el('label', { 'class': 'demo-speed-field' }, speedLabel, speed));

        function label() {
            bStep.textContent = ui('step');
            bOver.textContent = ui('over');
            if (bRun) bRun.textContent = pick(spec.runTo.label) || spec.runTo.mark;
            bPlay.textContent = timer ? ui('pause') : ui('play');
            bReset.textContent = ui('reset');
            speedLabel.textContent = ui('speed');
            speed.setAttribute('aria-label', ui('speed'));
        }

        label();
        renderLines();
        langHooks.push(function () { label(); renderLines(); });
        reset();

        return {
            element: el('div', { 'class': 'demo-stepper' }, controls, listing),
            controls: controls,
            listing: listing,
            reset: reset,
            pause: pause,
            position: function () { return pos; }
        };
    }

    /* ---------------------------------------------------------------
       Demos finden, laden, starten
       --------------------------------------------------------------- */
    var registry = {};      // name -> init
    var waiting = {};       // name -> [Bloecke, die auf die Anmeldung warten]
    var loading = {};       // src -> true

    function fail(box, key, detail) {
        var stage = box.querySelector('.demo-stage');
        stage.textContent = '';
        stage.appendChild(el('p', { 'class': 'demo-error' }, ui(key) + (detail ? ': ' + detail : '.')));
    }

    function start(box, init) {
        if (box.getAttribute('data-demo-started')) return;
        box.setAttribute('data-demo-started', '1');
        var options = {};
        Array.prototype.forEach.call(box.attributes, function (a) {
            if (a.name.indexOf('data-opt-') === 0) options[a.name.slice(9)] = a.value;
        });
        var langHooks = [];
        var ctx = {
            options: options,
            num: function (key, fallback) {
                var v = parseFloat(String(options[key] == null ? '' : options[key]).replace(',', '.'));
                return isFinite(v) ? v : fallback;
            },
            lang: lang,
            t: function (de, en) { return lang() === 'en' ? en : de; },
            onLang: function (fn) { langHooks.push(fn); },
            el: el, svg: svg, fmt: fmt, button: button,
            stepper: function (spec) { return stepper(spec, langHooks); }
        };
        document.addEventListener('lang-change', function () {
            langHooks.forEach(function (fn) { try { fn(); } catch (e) { /* eine Demo darf die anderen nicht stoeren */ } });
        });
        try {
            init(box.querySelector('.demo-stage'), ctx);
        } catch (e) {
            fail(box, 'runError', e && e.message);
            if (window.console) console.error(e);
        }
    }

    function register(name, init) {
        registry[name] = init;
        (waiting[name] || []).forEach(function (box) { start(box, init); });
        delete waiting[name];
    }

    function boot() {
        Array.prototype.forEach.call(document.querySelectorAll('.demo'), function (box) {
            var name = box.getAttribute('data-demo');
            var src = box.getAttribute('data-src');
            var inline = box.querySelector('.demo-code');
            if (inline) {
                var init;
                try {
                    init = new Function('root', 'ctx', inline.textContent);
                } catch (e) {
                    fail(box, 'runError', e && e.message);
                    return;
                }
                start(box, init);
            } else if (registry[name]) {
                start(box, registry[name]);
            } else if (src) {
                (waiting[name] = waiting[name] || []).push(box);
                if (loading[src]) return;
                loading[src] = true;
                var s = document.createElement('script');
                s.src = src;
                s.onload = function () {
                    // Geladen, aber unter anderem Namen angemeldet: sonst bliebe die Flaeche leer.
                    (waiting[name] || []).forEach(function (b) { fail(b, 'loadError', 'SiteDemo.register("' + name + '", …)'); });
                    delete waiting[name];
                };
                s.onerror = function () {
                    (waiting[name] || []).forEach(function (b) { fail(b, 'loadError', src.replace(/\?.*$/, '')); });
                    delete waiting[name];
                };
                document.head.appendChild(s);
            } else {
                fail(box, 'loadError', name);
            }
        });
    }

    window.SiteDemo = { register: register, el: el, svg: svg, fmt: fmt };

    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
    else boot();
}());
