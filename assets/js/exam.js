'use strict';

/*
 * Klausurrelevanz der Abschnitte einer Vorlesung (Daten und Dateien siehe
 * ExamRelevance.java).
 *
 * Jede Ueberschrift der Ebenen 1 bis 3 kann eine feste Kennung tragen - eine
 * Kommentarzeile "<!-- sid: k7f3q2 -->" direkt darunter, die der Browser hier
 * als Kommentarknoten hinter der Ueberschrift wiederfindet. Der Bau legt die
 * Auswahl der Vorlesung als window.EXAM_DATA neben die Seiten (exam-data.js):
 *
 *   { variants: ["Bachelor", "Master"] | [""],
 *     labels:   ["BA", "MA"],                    // Kurznamen fuer die Auswahl (sonst wie variants)
 *     noInfo:   true,                            // Vorgabe: Seiten ohne Angaben sagen nichts
 *     show:     true,                            // false nur im Bearbeitungsmodus: die Anzeige
 *                                                // ist nicht eingeschaltet (examShow=true fehlt)
 *     excluded: { "<fassung>": ["<sid>", ...] }, // nicht klausurrelevant
 *     info:     { "<fassung>": ["<sid>", ...] }, // Seiten mit Angaben (sid der ersten Ueberschrift)
 *     pages:    { "<seite>": "<sid der ersten Ueberschrift>" },
 *     outline:  { "<seite>": [[ebene, "<sid>" | null], ...] } }  // Ueberschriften jeder Seite
 *
 * Drei Zustaende: Eine Seite (= ein Eintrag im Seitenmenue) macht zunaechst
 * KEINE ANGABE - dann erscheint hier nichts. Hat sie Angaben, ist dort alles
 * klausurrelevant, was nicht als "nicht relevant" gefuehrt wird. Ein Kapitel gilt
 * mit allen seinen Abschnitten, die erste Ueberschrift fuer die ganze Seite.
 *
 * Auf Seiten mit Angaben:
 *   - jede Ueberschrift bekommt rechts ein Zeichen: gruener Haken = klausurrelevant,
 *     rotes Kreuz = nicht klausurrelevant; die Ueberschrift eines nicht relevanten
 *     Abschnitts ist ausserdem gedaempft gefaerbt, ebenso sein Eintrag im
 *     Inhaltsverzeichnis, der dasselbe Zeichen traegt.
 *   - im Seitenmenue traegt der Eintrag einer Seite den gruenen Haken, sobald dort auch
 *     nur ein Abschnitt klausurrelevant ist; ist nichts relevant, ist er gedaempft gefaerbt. Der
 *     Inhalt selbst bleibt unveraendert und ist immer vollstaendig zu sehen.
 *
 * Fuer die ganze Vorlesung, in der Kopfzeile neben dem Sprachumschalter:
 *   - ein Schalter blendet diese Kennzeichnung ein oder aus (aus =
 *     html.exam-quiet); am Inhalt aendert er nichts. Der Zustand wandert als
 *     Parameter "exam" (on | off) ueber alle Links mit (i18n.js, wie die Ansicht
 *     "view") und wird schon im Kopf der Seite gesetzt (header.ftl);
 *   - bei mehreren Fassungen eine Auswahl, mitgefuehrt als Parameter "examv".
 *
 * Bearbeitungsmodus (ExamEditServer setzt window.EXAM_EDIT): Kaestchen an jeder
 * Ueberschrift und im Inhaltsverzeichnis. Der erste entfernte Haken macht die
 * Seite zu einer Seite mit Angaben. Die Kennungen kommen dann nicht aus der
 * Seite, sondern der Reihe nach vom Server (n-te Ueberschrift der Seite = n-te
 * Ueberschrift der Markdown-Datei), der sie bei Bedarf vergibt. Eine Leiste
 * unter dem Seitentitel kann die Seite und - nach Rueckfrage mit
 * Schiebeschalter - die ganze Vorlesung zuruecksetzen.
 *
 * Die Beschriftungen fuer Lesende kann eine Site ueber ihre UI-Strings
 * (exam.on, exam.off, exam.toggle, exam.toggleShort, exam.variant) ueberschreiben.
 */
(function () {
    if (window.__examLoaded) return;
    window.__examLoaded = true;

    var EDIT = !!window.EXAM_EDIT;
    var html = document.documentElement;
    var article = document.querySelector('.page-article');
    if (!article) return;

    var TEXTS = {
        de: {
            title: 'Klausurrelevanz', on: 'klausurrelevant', off: 'nicht klausurrelevant',
            toggle: 'Klausurrelevanz anzeigen', toggleShort: 'Klausur', variant: 'Fassung',
            editInfo: 'Bearbeitungsmodus – diese Seite hat Angaben: Haken entfernen = nicht klausurrelevant.',
            editNone: 'Bearbeitungsmodus – keine Info zu dieser Seite. Der erste entfernte Haken macht sie zu einer Seite mit Angaben.',
            hiddenNote: 'Lesende sehen davon noch nichts: Die Anzeige ist nicht eingeschaltet (examShow=true in meta.properties).',
            markAll: 'Seite als vollständig klausurrelevant kennzeichnen', resetPage: 'Seite zurücksetzen (keine Info)',
            resetLecture: 'Vorlesung zurücksetzen …',
            saved: 'gespeichert', saving: 'speichere …', failed: 'Speichern fehlgeschlagen',
            stale: 'Die Seite passt nicht mehr zur Markdown-Datei (andere Überschriften). Bitte die Site neu bauen.',
            check: 'klausurrelevant',
            dlgTitle: 'Auswahl der Vorlesung zurücksetzen',
            dlgText: 'Alle Angaben zur Klausurrelevanz dieser Vorlesung werden gelöscht; jede Seite steht danach wieder auf „keine Info“. Die Kennungen im Markdown bleiben erhalten.',
            dlgOne: 'nur die Fassung „%s“', dlgAll: 'alle Fassungen',
            dlgSwitch: 'Zum Bestätigen den Schalter umlegen', dlgCancel: 'Abbrechen', dlgOk: 'Zurücksetzen'
        },
        en: {
            title: 'Exam relevance', on: 'relevant for the exam', off: 'not relevant for the exam',
            toggle: 'Show exam relevance', toggleShort: 'Exam', variant: 'Version',
            editInfo: 'Editing mode – this page has information: untick = not relevant for the exam.',
            editNone: 'Editing mode – no information for this page. The first unticked box makes it a page with information.',
            hiddenNote: 'Readers do not see any of this yet: the display is not switched on (examShow=true in meta.properties).',
            markAll: 'Mark the page as fully relevant for the exam', resetPage: 'Reset page (no information)',
            resetLecture: 'Reset lecture …',
            saved: 'saved', saving: 'saving …', failed: 'Saving failed',
            stale: 'The page no longer matches the Markdown file (different headings). Please rebuild the site.',
            check: 'relevant for the exam',
            dlgTitle: 'Reset the selection of the lecture',
            dlgText: 'All information on exam relevance of this lecture is deleted; every page is back to "no information" afterwards. The ids in the Markdown are kept.',
            dlgOne: 'only the version "%s"', dlgAll: 'all versions',
            dlgSwitch: 'Flip the switch to confirm', dlgCancel: 'Cancel', dlgOk: 'Reset'
        }
    };

    function lang() {
        var l = html.getAttribute('data-lang') || html.getAttribute('lang') || 'de';
        return l.toLowerCase().indexOf('en') === 0 ? 'en' : 'de';
    }
    function t(key) {
        var site = (window.I18N && window.I18N[lang()]) || {};
        return site['exam.' + key] || TEXTS[lang()][key];
    }
    function el(tag, cls, text) {
        var e = document.createElement(tag);
        if (cls) e.className = cls;
        if (text != null) e.textContent = text;
        return e;
    }
    function store(key, value) {
        try {
            if (value === undefined) return localStorage.getItem(key);
            localStorage.setItem(key, value);
        } catch (e) { /* kein Speicher: Einstellung gilt nur fuer diese Seite */ }
        return null;
    }

    function param(name) {
        var m = new RegExp('[?&]' + name + '=([^&#]*)').exec(location.search);
        return m ? decodeURIComponent(m[1].replace(/\+/g, ' ')) : null;
    }
    /* Zustand in alle Links und in die eigene Adresse uebernehmen (i18n.js). */
    function shareState() {
        if (window.__propagateState) window.__propagateState();
        if (window.__syncUrl) window.__syncUrl();
    }

    var SVG_NS = 'http://www.w3.org/2000/svg';
    /* Zeichen neben der Ueberschrift: Haken (relevant) oder Kreuz (nicht relevant). */
    function mark(off) {
        var svg = document.createElementNS(SVG_NS, 'svg');
        svg.setAttribute('class', 'exam-mark ' + (off ? 'exam-mark-off' : 'exam-mark-on'));
        svg.setAttribute('viewBox', '0 0 24 24');
        svg.setAttribute('role', 'img');
        svg.setAttribute('aria-label', t(off ? 'off' : 'on'));
        var title = document.createElementNS(SVG_NS, 'title');
        title.textContent = t(off ? 'off' : 'on');
        svg.appendChild(title);
        var path = document.createElementNS(SVG_NS, 'path');
        path.setAttribute('d', off ? 'M6 6l12 12M18 6L6 18' : 'M4.5 12.5l5 5L19.5 7');
        svg.appendChild(path);
        return svg;
    }

    /* ---------------------------------------------------------------
       Ueberschriften der Seite als Baum
       --------------------------------------------------------------- */
    var nodes = [].slice.call(article.querySelectorAll('h1, h2, h3')).filter(function (h) {
        return !h.closest('.page-toc, .exam-bar, .quiz, .demo, .sqlq, .exam-dialog');
    }).map(function (h, i) {
        return { el: h, ord: i, level: Number(h.tagName.charAt(1)), sid: domSid(h), parent: null, children: [] };
    });
    var stack = [];
    nodes.forEach(function (n) {
        while (stack.length && stack[stack.length - 1].level >= n.level) stack.pop();
        if (stack.length) { n.parent = stack[stack.length - 1]; n.parent.children.push(n); }
        stack.push(n);
    });
    if (!nodes.length) return;

    /* Kennung aus dem Kommentar direkt hinter der Ueberschrift. */
    function domSid(h) {
        var n = h.nextSibling;
        while (n && n.nodeType === 3 && !n.nodeValue.trim()) n = n.nextSibling;
        var m = n && n.nodeType === 8 ? /^\s*sid:\s*([a-z0-9]+)\s*$/.exec(n.nodeValue) : null;
        return m ? m[1] : null;
    }
    function nodeOf(h) {
        for (var i = 0; i < nodes.length; i++) if (nodes[i].el === h) return nodes[i];
        return null;
    }
    function descendants(n, out) {
        out = out || [];
        n.children.forEach(function (c) { out.push(c); descendants(c, out); });
        return out;
    }

    /* ---------------------------------------------------------------
       Zustand
       --------------------------------------------------------------- */
    var data = window.EXAM_DATA || { variants: [''], noInfo: true, excluded: {}, info: {}, pages: {} };
    var variant = '';
    var E = {};            // Schluessel der nicht relevanten Abschnitte (aktuelle Fassung)
    var busy = false;

    /* Im Bearbeitungsmodus hat eine Ueberschrift evtl. noch keine Kennung:
       dann steht ihre Position fuer sie, bis der Server eine vergeben hat. */
    function key(n) { return n.sid || '#' + n.ord; }
    function isOff(n) { return !!E[key(n)] || (!!n.parent && isOff(n.parent)); }
    function anyOffBelow(n) { return descendants(n).some(function (d) { return !!E[key(d)]; }); }
    function allOff(n) {
        return isOff(n) || (n.children.length > 0 && n.children.every(allOff));
    }

    /* Ist auf dieser Seite gar nichts relevant? */
    function pageOff() {
        return nodes.filter(function (n) { return !n.parent; }).every(allOff);
    }
    /* Dasselbe fuer eine andere Seite der Vorlesung, aus ihren Ueberschriften (data.outline). */
    function outlineOff(page, sid) {
        var list = (data.outline || {})[page];
        if (!list || !list.length) return !!E[sid];
        var roots = [], st = [];
        list.forEach(function (h) {
            var n = { level: h[0], sid: h[1], children: [] };
            while (st.length && st[st.length - 1].level >= n.level) st.pop();
            if (st.length) st[st.length - 1].children.push(n); else roots.push(n);
            st.push(n);
        });
        function off(n) { return (!!n.sid && !!E[n.sid]) || (n.children.length > 0 && n.children.every(off)); }
        return roots.every(off);
    }

    /* Hat die Seite in der Fassung v Angaben? Die erste Ueberschrift steht fuer die Seite. */
    function marked(v) {
        var sid = nodes[0].sid;
        return !!sid && (data.info[v] || []).indexOf(sid) >= 0;
    }
    function hasInfo(v) { return data.noInfo === false || marked(v); }
    /* Hat die Vorlesung ueberhaupt Angaben? Dann gibt es die Schalter in der Kopfzeile. */
    function lectureHasInfo() {
        return data.noInfo === false || data.variants.some(function (v) { return (data.info[v] || []).length > 0; });
    }

    function lectureKey() {
        // .../<vorlesung>/<sprache>/<seite>.html -> alles vor der Sprache
        return location.pathname.replace(/[^/]*\/[^/]*$/, '');
    }
    function chooseVariant(name) {
        variant = data.variants.indexOf(name) >= 0 ? name : data.variants[0];
        // Fuer i18n.js: bei mehreren Fassungen wandert die Wahl als "examv" ueber die Links.
        if (data.variants.length > 1) html.setAttribute('data-exam-variant', variant);
        E = {};
        (data.excluded[variant] || []).forEach(function (sid) { E[sid] = true; });
    }

    /* ---------------------------------------------------------------
       Darstellung
       --------------------------------------------------------------- */
    var bar = null, statusEl = null, noteEl = null;

    function slidesOrBody() {
        var inner = [].slice.call(article.querySelectorAll('.slide-inner'));
        return inner.length ? inner : [article];
    }

    function render() {
        [].forEach.call(article.querySelectorAll('.exam-off'), function (e) { e.classList.remove('exam-off'); });
        [].forEach.call(article.querySelectorAll('.exam-on'), function (e) { e.classList.remove('exam-on'); });
        [].forEach.call(article.querySelectorAll('.exam-mark'), function (e) { e.remove(); });

        // Ohne Angaben wird auf der Seite nichts gekennzeichnet.
        var show = hasInfo(variant);

        // Ueberschriften: Faerbung und Zeichen rechts daneben.
        if (show) nodes.forEach(function (n) {
            var off = allOff(n);
            n.el.classList.add(off ? 'exam-off' : 'exam-on');
            n.el.appendChild(mark(off));
        });

        // Inhaltsverzeichnis der Seite
        [].forEach.call(article.querySelectorAll('.page-toc a[href^="#"]'), function (a) {
            var target = document.getElementById(decodeURIComponent(a.getAttribute('href').slice(1)));
            var n = target ? nodeOf(target.closest('h1, h2, h3')) : null;
            if (n && a.parentNode) a.parentNode.classList.toggle('exam-off', show && allOff(n));
            // Dasselbe Zeichen wie an der Ueberschrift auch am Eintrag im Inhaltsverzeichnis.
            if (n && show) a.appendChild(mark(allOff(n)));
        });

        // Seitenmenue: Haken, sobald auf der Seite irgendetwas relevant ist, sonst gedaempft;
        // im Bearbeitungsmodus ausserdem, welche Seiten Angaben haben.
        [].forEach.call(document.querySelectorAll('.sidebar-nav .nav-scroll .exam-mark'), function (e) { e.remove(); });
        var here = (/([^\/]+)\.html$/.exec(location.pathname) || [])[1] || 'index';
        [].forEach.call(document.querySelectorAll('.sidebar-nav .nav-scroll a[href]'), function (a) {
            var m = /([^\/?#]+)\.html(?:[?#].*)?$/.exec(a.getAttribute('href'));
            var sid = m ? data.pages[m[1]] : null;
            var info = !!sid && (data.noInfo === false || (data.info[variant] || []).indexOf(sid) >= 0);
            var off = info && (m[1] === here ? pageOff() : outlineOff(m[1], sid));
            a.classList.toggle('exam-off', off);
            a.classList.toggle('exam-on', info && !off);
            a.classList.toggle('exam-has-info', EDIT && info);
            if (info && !off) a.appendChild(mark(false));
        });

        if (EDIT) nodes.forEach(function (n) {
            (n.checks || []).forEach(function (c) {
                var below = anyOffBelow(n);
                c.checked = !isOff(n) && !below;
                c.indeterminate = !allOff(n) && below;
                c.disabled = busy;
            });
        });

        updateBar();
    }

    /* Schalter fuer die ganze Vorlesung in der Kopfzeile, vor dem Sprachumschalter:
       Fassung (bei mehreren) und Kennzeichnung an/aus. */
    var controls = null;
    function buildControls() {
        if (controls) controls.remove();
        controls = null;
        var anchor = document.querySelector('.site-header .lang-switch');
        if (!anchor || !(EDIT || lectureHasInfo())) return;
        controls = el('div', 'exam-controls');
        var sel = null;
        if (data.variants.length > 1) {
            sel = el('select', 'exam-variant');
            sel.title = t('title') + ' – ' + t('variant');
            sel.setAttribute('aria-label', t('title') + ' – ' + t('variant'));
            data.variants.forEach(function (v, i) {
                // Kurzname (examVariantLabels) spart Platz in der Kopfzeile; der volle Name als Tooltip.
                var o = el('option', null, (data.labels || [])[i] || v);
                o.title = v;
                o.value = v;
                o.selected = v === variant;
                sel.appendChild(o);
            });
            sel.addEventListener('change', function () {
                chooseVariant(sel.value);
                store('examVariant:' + lectureKey(), variant);
                render();
                shareState();
            });
        }
        // Der Schalter gehoert zur Anzeige fuer Lesende: ohne examShow=true gibt es ihn
        // nicht (das betrifft hier nur den Bearbeitungsmodus - Lesende bekommen dieses
        // Skript dann gar nicht), und die Kennzeichnung ist dort immer zu sehen.
        if (data.show === false) {
            html.classList.remove('exam-quiet');
            if (sel) { controls.appendChild(sel); anchor.parentNode.insertBefore(controls, anchor); }
            return;
        }
        var btn = el('button', 'exam-toggle');
        btn.type = 'button';
        btn.title = t('toggle');
        btn.setAttribute('aria-label', t('toggle'));
        btn.appendChild(mark(false));
        btn.appendChild(el('span', 'exam-toggle-label', t('toggleShort')));
        function sync() { btn.setAttribute('aria-pressed', html.classList.contains('exam-quiet') ? 'false' : 'true'); }
        btn.addEventListener('click', function () {
            html.classList.toggle('exam-quiet');
            store('examMarks', html.classList.contains('exam-quiet') ? 'off' : 'on');
            sync();
            shareState();
        });
        sync();
        // Erst der Schalter, daran ohne Luecke die Auswahl der Fassung.
        controls.appendChild(btn);
        if (sel) controls.appendChild(sel);
        anchor.parentNode.insertBefore(controls, anchor);
        // Merker fuer i18n.js: ab jetzt "exam" (und ggf. "examv") an alle Links haengen.
        html.classList.add('has-exam');
        shareState();
    }

    var legendEl = null, actionsEl = null;

    /* Leiste unter dem Seitentitel - nur im Bearbeitungsmodus. */
    function buildBar() {
        bar = el('div', 'exam-bar');
        bar.appendChild(el('strong', 'exam-bar-title', t('title')));
        legendEl = el('span', 'exam-bar-legend');
        bar.appendChild(legendEl);
        statusEl = el('span', 'exam-bar-status');
        bar.appendChild(statusEl);
        actionsEl = el('div', 'exam-bar-actions');
        bar.appendChild(actionsEl);
        noteEl = el('div', 'exam-bar-note');
        bar.appendChild(noteEl);
        // Unter den Seitentitel (und dessen Kennungs-Kommentar), sonst an den Anfang.
        var h1 = nodes[0].level === 1 ? nodes[0].el : null;
        if (h1 && h1.parentNode) {
            var after = h1.nextSibling;
            while (after && (after.nodeType === 8 || (after.nodeType === 3 && !after.nodeValue.trim()))) after = after.nextSibling;
            h1.parentNode.insertBefore(bar, after);
        } else {
            var first = slidesOrBody()[0];
            first.insertBefore(bar, first.firstChild);
        }
    }

    function button(text, fn, cls) {
        var b = el('button', 'exam-btn' + (cls ? ' ' + cls : ''), text);
        b.type = 'button';
        b.disabled = busy;
        b.addEventListener('click', fn);
        return b;
    }

    function updateBar() {
        if (!bar) return;
        var show = hasInfo(variant);
        legendEl.textContent = (data.variants.length > 1 ? t('variant') + ' „' + variant + '“ – ' : '')
            + (show ? t('editInfo') : t('editNone')) + (data.show === false ? ' ' + t('hiddenNote') : '');
        actionsEl.textContent = '';
        if (!show) actionsEl.appendChild(button(t('markAll'), function () { save({ info: 'on' }); }));
        if (marked(variant)) actionsEl.appendChild(button(t('resetPage'), function () { save({ resetPage: '1' }); }));
        actionsEl.appendChild(button(t('resetLecture'), resetDialog, 'exam-btn-danger'));
    }

    /* ---------------------------------------------------------------
       Bearbeiten
       --------------------------------------------------------------- */
    function setOff(n) {
        descendants(n).forEach(function (d) { delete E[key(d)]; });
        E[key(n)] = true;
    }
    /* Einen Abschnitt wieder relevant machen: steht ein Kapitel darueber als
       Ganzes auf "nicht relevant", wird das auf dessen uebrige Abschnitte verteilt. */
    function setOn(n) {
        var path = [];
        for (var a = n; a; a = a.parent) path.unshift(a);
        for (var i = 0; i < path.length - 1; i++) {
            if (E[key(path[i])]) {
                delete E[key(path[i])];
                path[i].children.forEach(function (c) { if (c !== path[i + 1]) E[key(c)] = true; });
            }
        }
        delete E[key(n)];
        descendants(n).forEach(function (d) { delete E[key(d)]; });
    }

    function status(text, cls) {
        if (statusEl) { statusEl.textContent = text; statusEl.className = 'exam-bar-status' + (cls ? ' ' + cls : ''); }
    }
    function notes(list) {
        if (!noteEl) return;
        noteEl.textContent = '';
        (list || []).forEach(function (n) { noteEl.appendChild(el('p', null, n)); });
    }

    function applyServer(res) {
        data = res.data;
        if (res.headings.length !== nodes.length || res.headings.some(function (h, i) { return h.level !== nodes[i].level; })) {
            notes([t('stale')]);
            return false;
        }
        res.headings.forEach(function (h, i) { nodes[i].sid = h.sid; });
        chooseVariant(variant);
        return true;
    }

    function request(method, url, fields) {
        var body = fields ? Object.keys(fields).map(function (k) {
            return encodeURIComponent(k) + '=' + encodeURIComponent(fields[k]);
        }).join('&') : null;
        return fetch(url, {
            method: method,
            headers: body ? { 'Content-Type': 'application/x-www-form-urlencoded' } : undefined,
            body: body
        }).then(function (r) { return r.json(); }).then(function (res) {
            if (!res.ok) throw new Error(res.error || 'error');
            return res;
        });
    }

    /* Schickt eine Aenderung zum Server; before = Zustand, der bei einem Fehler wieder gilt. */
    function send(url, fields, before) {
        busy = true;
        status(t('saving'));
        render();
        fields.path = location.pathname;
        return request('POST', url, fields).then(function (res) {
            busy = false;
            if (applyServer(res)) { status(t('saved'), 'exam-ok'); notes(res.notes); }
            render();
        }).catch(function (e) {
            busy = false;
            if (before) E = before;
            status(t('failed') + ': ' + e.message, 'exam-fail');
            render();
        });
    }

    function save(extra, before) {
        var fields = { variant: variant };
        Object.keys(extra).forEach(function (k) { fields[k] = extra[k]; });
        return send('/__exam/save', fields, before);
    }

    function toggle(n) {
        if (busy) return;
        var before = {};
        Object.keys(E).forEach(function (k) { before[k] = true; });
        if (!isOff(n) && !anyOffBelow(n)) setOff(n); else setOn(n);

        var add = [], remove = [];
        nodes.forEach(function (x) {
            var k = key(x);
            if (E[k] && !before[k]) add.push(x.ord);
            if (!E[k] && before[k]) remove.push(x.ord);
        });
        save({ add: add.join(','), remove: remove.join(',') }, before);
    }

    function addChecks() {
        nodes.forEach(function (n) {
            n.checks = [];
            function make() {
                var c = el('input', 'exam-check');
                c.type = 'checkbox';
                c.title = t('check');
                c.setAttribute('aria-label', t('check'));
                c.addEventListener('click', function (ev) { ev.stopPropagation(); });
                c.addEventListener('change', function () { toggle(n); });
                n.checks.push(c);
                return c;
            }
            n.el.insertBefore(make(), n.el.firstChild);
            var anchor = n.el.querySelector('a[id]');
            var id = anchor ? anchor.id : n.el.id;
            if (id) [].forEach.call(article.querySelectorAll('.page-toc a[href="#' + (window.CSS && CSS.escape ? CSS.escape(id) : id) + '"]'), function (a) {
                a.parentNode.insertBefore(make(), a);
            });
        });
    }

    /* Rueckfrage vor dem Zuruecksetzen der ganzen Vorlesung: erst der umgelegte
       Schiebeschalter gibt den Knopf frei. */
    function resetDialog() {
        if (busy) return;
        var overlay = el('div', 'exam-dialog-overlay');
        var dlg = el('div', 'exam-dialog');
        dlg.setAttribute('role', 'dialog');
        dlg.setAttribute('aria-modal', 'true');
        dlg.appendChild(el('h4', 'exam-dialog-title', t('dlgTitle')));
        dlg.appendChild(el('p', null, t('dlgText')));

        var scope = null;
        if (data.variants.length > 1) {
            scope = el('div', 'exam-dialog-scope');
            [[variant, t('dlgOne').replace('%s', variant)], ['*', t('dlgAll')]].forEach(function (opt, i) {
                var label = el('label');
                var r = el('input');
                r.type = 'radio';
                r.name = 'exam-reset-scope';
                r.value = opt[0];
                r.checked = i === 0;
                label.appendChild(r);
                label.appendChild(el('span', null, ' ' + opt[1]));
                scope.appendChild(label);
            });
            dlg.appendChild(scope);
        }

        var sw = el('label', 'exam-switch');
        var swInput = el('input');
        swInput.type = 'checkbox';
        sw.appendChild(swInput);
        sw.appendChild(el('span', 'exam-switch-track'));
        sw.appendChild(el('span', 'exam-switch-label', t('dlgSwitch')));
        dlg.appendChild(sw);

        var buttons = el('div', 'exam-dialog-buttons');
        function close() { overlay.remove(); document.removeEventListener('keydown', onKey); }
        function onKey(e) { if (e.key === 'Escape') close(); }
        var ok = button(t('dlgOk'), function () {
            var fields = { confirm: 'yes' };
            var chosen = scope ? scope.querySelector('input:checked').value : '*';
            if (chosen !== '*') fields.variant = chosen;
            close();
            send('/__exam/reset', fields);
        }, 'exam-btn-danger');
        ok.disabled = true;
        swInput.addEventListener('change', function () { ok.disabled = !swInput.checked; });
        buttons.appendChild(button(t('dlgCancel'), close));
        buttons.appendChild(ok);
        dlg.appendChild(buttons);

        overlay.appendChild(dlg);
        overlay.addEventListener('click', function (e) { if (e.target === overlay) close(); });
        document.addEventListener('keydown', onKey);
        document.body.appendChild(overlay);
        swInput.focus();
    }

    /* ---------------------------------------------------------------
       Start
       --------------------------------------------------------------- */
    /* html.exam-quiet (Kennzeichnung aus) setzt bereits das Kopf-Skript (header.ftl):
       Parameter "exam" vor gespeicherter Wahl. Die Fassung: Parameter "examv" vor gespeicherter Wahl. */
    function startVariant() { return param('examv') || store('examVariant:' + lectureKey()) || data.variants[0]; }

    if (EDIT) {
        request('GET', '/__exam/page?path=' + encodeURIComponent(location.pathname)).then(function (res) {
            data = res.data;
            chooseVariant(startVariant());
            buildControls();
            buildBar();
            if (applyServer(res)) addChecks();
            render();
        }).catch(function () {
            // Keine Vorlesungsseite (Startseite, Suche ...) oder Server weg: nichts anbieten.
        });
    } else {
        chooseVariant(startVariant());
        buildControls();
        render();
    }

    document.addEventListener('lang-change', function () {
        buildControls();
        if (bar) { bar.remove(); buildBar(); }
        render();
    });
}());
