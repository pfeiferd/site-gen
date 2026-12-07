    </main>
</div>
</div><#-- .page-scroll -->

<#if isLecture && !documentOnly>
<div class="slide-nav" aria-label="Folien-Navigation">
    <button type="button" class="slide-nav-btn slide-prev" aria-label="Vorherige Folie"><svg class="slide-nav-icon" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="15 18 9 12 15 6"/></svg></button>
    <span class="slide-counter" aria-live="polite"></span>
    <button type="button" class="slide-nav-btn slide-next" aria-label="Nächste Folie"><svg class="slide-nav-icon" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="9 18 15 12 9 6"/></svg></button>
</div>
</#if>

<#-- Laufender Fuss der Dokument-Druckansicht (nur beim Drucken sichtbar, per CSS
     via position:fixed am unteren Rand jeder Druckseite wiederholt). Inhalt wie
     beim Folien-Fuss: Vorlesung &ndash; Thema links, Copyright rechts. -->
<#if isLecture>
<#-- Copyright ohne Hochschulname: im Dokument-Druck fehlt sonst der Platz und die
     Zeile bricht um. Der Folien-Fuss (page.ftl) enthaelt den Namen weiterhin. -->
<footer class="doc-print-footer" aria-hidden="true">
    <span class="slide-footer-title">${curTitle}<#if (content.title)?has_content> &ndash; ${content.title}</#if></span>
    <span class="slide-footer-credit">&copy; ${(content.copyrightYear)!"2026"} &middot; ${lecturerName}</span>
</footer>
</#if>

<#-- Das Aenderungsdatum wird sprachabhaengig ausgegeben: numerisch tagzuerst
     (dd.MM.yyyy) fuer DE, monatzuerst (MM/dd/yyyy) fuer EN. Die EN-Variante
     haengt als data-i18n-en am Datum und wird von i18n.js eingesetzt. -->
<footer class="site-footer">
    <div class="footer-inner">
        <#-- footerOrg (aus content/meta.properties) ersetzt die Kette
             "Dozent – Fakultaet, Hochschule" durch einen einzigen Traeger -
             fuer Sites, die keine Hochschulstruktur haben. -->
        <#-- footerOrg wird genau so ausgegeben, wie es in meta.properties steht:
             die Zeichensetzung am Ende ("... e.V.") gehoert in den Wert, nicht
             ins Template. -->
        <#assign fOrg = (content.footerOrg!"") />
        <#-- Mehrere Dozenten: Namen in lecturerName mit "|" getrennt, die
             Profilseiten in lecturerUrl (und lecturerUrlEn) in derselben
             Reihenfolge ebenfalls mit "|" - jeder Name bekommt seinen eigenen
             Link; fehlt eine Adresse, steht der Name als Text. -->
        <#assign lNames  = lecturerName?split("|") />
        <#assign lUrls   = lecturerUrl?split("|") />
        <#assign lUrlsEn = lecturerUrlEn?split("|") />
        &copy; ${(content.copyrightYear)!"2026"}. <#if fOrg?has_content><@linked url=lecturerUrl urlEn=lecturerUrlEn>${fOrg}</@linked><#else><#list lNames as ln><#assign lu = (lUrls[ln?index]!"")?trim /><#assign lue = (lUrlsEn[ln?index]!lu)?trim /><@linked url=lu urlEn=lue>${ln?trim}</@linked><#if !ln?is_last> | </#if></#list> – <@linked url=facultyUrl urlEn=facultyUrlEn><span data-i18n-de="${facultyNameFlat?html}" data-i18n-en="${facultyNameEnFlat?html}">${facultyNameFlat}</span></@linked>, <@linked url=universityUrl urlEn=universityUrlEn><span data-i18n-de="${universityName?html}" data-i18n-en="${universityNameEn?html}">${universityName}</span></@linked>.</#if> <span data-i18n="footer.modified">${ui('footer.modified', 'Zuletzt geändert am')}</span> <span data-i18n-de="${.now?string("dd.MM.yyyy")}" data-i18n-en="${.now?string("MM/dd/yyyy")}">${.now?string("dd.MM.yyyy")}</span>.
    </div>
</footer>

<#-- Bild-Lightbox: Klick auf ein Inhaltsbild oeffnet die Vollansicht ueber der
     ganzen Seite; Klick auf den Hintergrund, das Schliessen-Kreuz oder Esc
     schliesst sie wieder. Icons (Vorlesungskacheln) sind ausgenommen. -->
<script>
(function () {
    var imgs = [].slice.call(document.querySelectorAll('.page-article-body img'))
        .filter(function (img) {
            /* Icons (Vorlesungskacheln) und Bilder, die Teil eines Bedienelements
               sind (z. B. ein Logo im Absendeknopf eines Formulars), sind keine
               Inhaltsbilder - dort wuerde die Vollansicht die Bedienung stoeren. */
            return !img.classList.contains('lecture-card-icon')
                && !(img.closest && img.closest('button'));
        });
    if (!imgs.length) return;

    var overlay = document.createElement('div');
    overlay.className = 'img-lightbox';
    overlay.setAttribute('role', 'dialog');
    overlay.setAttribute('aria-modal', 'true');

    var big = document.createElement('img');
    big.alt = '';

    var close = document.createElement('button');
    close.type = 'button';
    close.className = 'img-lightbox-close';
    close.setAttribute('aria-label', 'Schließen');
    /* SVG statt Schriftzeichen: bleibt beim Zoomen scharf und sitzt mittig. */
    close.innerHTML = '<svg viewBox="0 0 16 16" aria-hidden="true" focusable="false">'
        + '<path d="M3 3 13 13M13 3 3 13" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" fill="none"/></svg>';

    /* Der Knopf haengt rechts oben am Bild selbst (Rahmen), nicht in der
       Fensterecke - so bleibt er beim Zoomen ins Bild laenger sichtbar. */
    var frame = document.createElement('div');
    frame.className = 'img-lightbox-frame';
    frame.appendChild(big);
    frame.appendChild(close);
    overlay.appendChild(frame);
    document.body.appendChild(overlay);

    /* Ist das Bild in einen Link auf eine Bilddatei gehuellt (klassische
       Galerie: Miniatur verlinkt auf die Vollansicht), zeigt die Lightbox
       das verlinkte Bild - und der Link wird nicht mehr verfolgt, sonst
       verliesse der Klick die Seite. Andere Links bleiben unangetastet. */
    var IMG_FILE = /\.(png|jpe?g|gif|svg|webp|avif)(\?.*)?$/i;
    function fullSource(img) {
        var a = img.closest && img.closest('a[href]');
        if (a && IMG_FILE.test(a.getAttribute('href'))) return a.href;
        return img.currentSrc || img.src;
    }
    function open(img) {
        big.src = fullSource(img);
        big.alt = img.alt || '';
        overlay.classList.add('open');
        document.documentElement.style.overflow = 'hidden';
    }
    function hide() {
        overlay.classList.remove('open');
        document.documentElement.style.overflow = '';
        big.removeAttribute('src');
    }

    imgs.forEach(function (img) {
        img.addEventListener('click', function (e) {
            if (fullSource(img) !== (img.currentSrc || img.src)) e.preventDefault();
            open(img);
        });
    });
    /* Klick auf den Hintergrund oder das Kreuz schliesst; Klick auf das Bild
       selbst laesst die Ansicht offen. */
    overlay.addEventListener('click', function (e) {
        if (e.target !== big && e.target !== frame) hide();
    });
    document.addEventListener('keydown', function (e) {
        if (e.key === 'Escape' && overlay.classList.contains('open')) hide();
    });
}());
</script>
<script>window.I18N={"de":{<#if (content.i18nDe)??><#list content.i18nDe?keys as k>"${k?js_string}":"${(content.i18nDe[k])?js_string}"<#sep>,</#sep></#list></#if>},"en":{<#if (content.i18nEn)??><#list content.i18nEn?keys as k>"${k?js_string}":"${(content.i18nEn[k])?js_string}"<#sep>,</#sep></#list></#if>}};</script>
<script src="${content.rootpath}js/i18n.js?v=${.now?long?c}"></script>
<script src="${content.rootpath}js/search.js?v=${.now?long?c}"></script>
<script>
(function () {
    var header  = document.querySelector('.site-header');
    if (!header) return;
    /* Tastatur: Der Inhalt scrollt in .page-scroll, nicht im Fenster. Solange
       nichts anderes den Fokus hat, bekommt ihn der Scrollbereich, damit Pfeile,
       Bild auf/ab und Leertaste wie gewohnt wirken. Die Hoehen von Kopf- und
       Fusszeile braucht hier niemand mehr: das Layout (style.css,
       "SEITENRAHMEN") verteilt sie ohne Skript. */
    var scroller = document.querySelector('.page-scroll');
    function focusScroller() {
        var a = document.activeElement;
        if (scroller && (!a || a === document.body)) { try { scroller.focus({ preventScroll: true }); } catch (e) {} }
    }
    focusScroller();
    window.addEventListener('pageshow', focusScroller);

    /* Verlauf (Zurueck/Vor) innerhalb einer Seite: Nach einem Sprung ueber eine
       Sprungmarke stellt der Browser beim Zurueckgehen nur die Scrollposition des
       Fensters wieder her - der Inhalt scrollt aber in .page-scroll. Deshalb merkt
       sich jeder Verlaufseintrag seine Position selbst (history.state.pageScroll)
       und bekommt sie bei "popstate" zurueck. Ohne gemerkte Position geht es zur
       Sprungmarke der Adresse, sonst an den Seitenanfang. */
    if (scroller && window.history && history.replaceState) {
        var rememberTimer = null;
        var rememberScroll = function () {
            clearTimeout(rememberTimer);
            try {
                var st = {}, old = history.state, k;
                if (old && typeof old === 'object') for (k in old) st[k] = old[k];
                st.pageScroll = scroller.scrollTop;
                /* Ohne drittes Argument: die Adresse (samt Sprungmarke) bleibt unveraendert. */
                history.replaceState(st, document.title);
            } catch (e) {}
        };
        var jumpTo = function (top) {
            try { scroller.scrollTo({ top: top, behavior: 'instant' }); } catch (e) { scroller.scrollTop = top; }
        };
        /* Vor dem Sprung die aktuelle Position im (noch aktuellen) Eintrag festhalten. */
        document.addEventListener('click', function (e) {
            var a = e.target && e.target.closest ? e.target.closest('a[href]') : null;
            if (a && (a.getAttribute('href') || '').charAt(0) === '#') rememberScroll();
        }, true);
        scroller.addEventListener('scroll', function () {
            clearTimeout(rememberTimer);
            rememberTimer = setTimeout(rememberScroll, 200);
        }, { passive: true });
        window.addEventListener('popstate', function () {
            clearTimeout(rememberTimer);
            if (document.documentElement.classList.contains('mode-slides')) return;
            var st = history.state;
            if (st && typeof st.pageScroll === 'number') { jumpTo(st.pageScroll); return; }
            var id = '';
            try { id = decodeURIComponent((location.hash || '').slice(1)); } catch (e) {}
            var el = id ? document.getElementById(id) : null;
            if (el && el.scrollIntoView) {
                try { el.scrollIntoView({ behavior: 'instant', block: 'start' }); } catch (e2) { el.scrollIntoView(); }
            } else {
                jumpTo(0);
            }
        });

        /* Zurueck/Vor von einer ANDEREN Seite (oder Neuladen): Die Seite wird neu
           aufgebaut, ihr Verlaufseintrag kennt aber noch die gemerkte Position.
           Sie wird sofort, nach dem Laden und nach dem Formelsatz wiederhergestellt
           (Bilder und MathJax verschieben das Layout noch) - bis der Leser selbst
           scrollt oder klickt. */
        var pendingScroll = null;
        try {
            var navEntry = (performance.getEntriesByType && performance.getEntriesByType('navigation')[0]) || null;
            var navType = navEntry ? navEntry.type : '';
            var st0 = history.state;
            if ((navType === 'back_forward' || navType === 'reload') && st0 && typeof st0.pageScroll === 'number') {
                pendingScroll = st0.pageScroll;
            }
        } catch (e) {}
        window.__restorePageScroll = function () {
            if (pendingScroll === null || document.documentElement.classList.contains('mode-slides')) return false;
            jumpTo(pendingScroll);
            return true;
        };
        if (pendingScroll !== null) {
            var dropPending = function () { pendingScroll = null; };
            ['wheel', 'touchstart', 'pointerdown', 'keydown'].forEach(function (ev) {
                window.addEventListener(ev, dropPending, { passive: true, capture: true });
            });
            window.__restorePageScroll();
            window.addEventListener('load', function () {
                window.__restorePageScroll();
                var mj = window.MathJax && MathJax.startup && MathJax.startup.promise;
                var last = function () { window.__restorePageScroll(); setTimeout(dropPending, 0); };
                if (mj && mj.then) mj.then(last, last); else setTimeout(last, 50);
            });
        }
    }

    var navHeader = document.querySelector('.nav-header');
    var toggle    = document.querySelector('.nav-toggle');
    function syncAria() {
        var collapsed = document.documentElement.classList.contains('nav-collapsed');
        if (toggle) toggle.setAttribute('aria-expanded', collapsed ? 'false' : 'true');
    }
    var expandTimer;
    function toggleNav() {
        var html = document.documentElement;
        var willCollapse = !html.classList.contains('nav-collapsed');
        clearTimeout(expandTimer);
        if (willCollapse) {
            html.classList.remove('nav-expanding');
            html.classList.add('nav-collapsed');
        } else {
            html.classList.add('nav-expanding');
            html.classList.remove('nav-collapsed');
            expandTimer = setTimeout(function () {
                html.classList.remove('nav-expanding');
            }, 200);
        }
        try { localStorage.setItem('navCollapsed', willCollapse ? '1' : '0'); } catch (e) {}
        syncAria();
        /* Sidebar-Zustand hat sich geaendert -> Links neu dekorieren + eigene URL syncen. */
        if (window.__propagateState) window.__propagateState();
        if (window.__syncUrl) window.__syncUrl();
    }

    syncAria();
    if (window.__propagateState) window.__propagateState();
    if (navHeader) navHeader.addEventListener('click', toggleNav);

    /* Kopfbereich ein-/ausklappen - analog zur Seitenleiste. */
    var headerBar    = document.querySelector('.header-toggle-bar');
    var headerToggle = document.querySelector('.header-toggle');
    function syncHeaderAria() {
        var collapsed = document.documentElement.classList.contains('header-collapsed');
        if (headerToggle) headerToggle.setAttribute('aria-expanded', collapsed ? 'false' : 'true');
    }
    var headerExpandTimer;
    function toggleHeader() {
        var html = document.documentElement;
        var willCollapse = !html.classList.contains('header-collapsed');
        clearTimeout(headerExpandTimer);
        if (willCollapse) {
            html.classList.remove('header-expanding');
            html.classList.add('header-collapsed');
        } else {
            /* Inhalt bleibt waehrend des Aufklappens ausgeblendet (wie bei der
               Seitenleiste), damit er nicht bei halber Hoehe aufblitzt. */
            html.classList.add('header-expanding');
            html.classList.remove('header-collapsed');
            headerExpandTimer = setTimeout(function () {
                html.classList.remove('header-expanding');
            }, 200);
        }
        try { localStorage.setItem('headerCollapsed', willCollapse ? '1' : '0'); } catch (e) {}
        syncHeaderAria();
        if (window.__propagateState) window.__propagateState();
        if (window.__syncUrl) window.__syncUrl();
    }

    syncHeaderAria();
    if (headerBar) headerBar.addEventListener('click', toggleHeader);

    /* Nachtmodus: data-theme am <html> umschalten und die Wahl merken. Den
       Anfangswert setzt bereits das Kopf-Skript, hier wird nur getauscht. */
    var themeBtn = document.querySelector('.theme-toggle');
    function syncThemeAria() {
        var dark = document.documentElement.getAttribute('data-theme') === 'dark';
        if (themeBtn) themeBtn.setAttribute('aria-pressed', dark ? 'true' : 'false');
    }
    function toggleTheme() {
        var html = document.documentElement;
        var next = html.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
        html.setAttribute('data-theme', next);
        /* Ab jetzt ist die Anzeige ausdruecklich gewaehlt -> sie wandert als
           Parameter 'theme' mit, wie Sprache, Seitenleiste und Ansicht. */
        html.setAttribute('data-theme-chosen', '1');
        try { localStorage.setItem('theme', next); } catch (e) {}
        syncThemeAria();
        if (window.__propagateState) window.__propagateState();
        if (window.__syncUrl) window.__syncUrl();
    }
    syncThemeAria();
    if (themeBtn) themeBtn.addEventListener('click', toggleTheme);

    /* Vollbild ueber die Fullscreen-API: blendet die Browser-Oberflaeche aus.
       Der Zustand wird NICHT gemerkt - Vollbild laesst sich ohne Nutzergeste
       ohnehin nicht wiederherstellen. */
    var fsBtn = document.querySelector('.fullscreen-toggle');
    function fsElement() {
        return document.fullscreenElement || document.webkitFullscreenElement || null;
    }
    /* Vollbild blendet nur die Browser-Oberflaeche aus. Kopfzeile und
       Seitenleiste behalten bewusst ihren Zustand - sie werden ueber ihre
       eigenen Umschalter gesteuert. */
    function syncFullscreen() {
        var on = !!fsElement();
        document.documentElement.classList[on ? 'add' : 'remove']('is-fullscreen');
        if (fsBtn) fsBtn.setAttribute('aria-pressed', on ? 'true' : 'false');
    }
    function toggleFullscreen() {
        var el = document.documentElement;
        if (!fsElement()) {
            var req = el.requestFullscreen || el.webkitRequestFullscreen;
            if (req) { try { var r = req.call(el); if (r && r.catch) r.catch(function () {}); } catch (e) {} }
        } else {
            var exit = document.exitFullscreen || document.webkitExitFullscreen;
            if (exit) { try { var x = exit.call(document); if (x && x.catch) x.catch(function () {}); } catch (e) {} }
        }
    }
    /* Auch Esc / F11 aendern den Zustand -> am Ereignis nachfuehren, nicht am Klick. */
    document.addEventListener('fullscreenchange', syncFullscreen);
    document.addEventListener('webkitfullscreenchange', syncFullscreen);
    if (!(document.fullscreenEnabled || document.webkitFullscreenEnabled)) {
        document.documentElement.classList.add('no-fullscreen');
    }
    syncFullscreen();
    if (fsBtn) fsBtn.addEventListener('click', toggleFullscreen);
}());
</script>
<script>
/* Ansicht-Umschalter (Dokument / Slides) + Folien-Navigation */
(function () {
    var html    = document.documentElement;
    var slides  = [].slice.call(document.querySelectorAll('.page-article-body > .slide'));
    var btns    = [].slice.call(document.querySelectorAll('.view-switch-btn'));
    var nav     = document.querySelector('.slide-nav');
    var prevBtn = nav ? nav.querySelector('.slide-prev') : null;
    var nextBtn = nav ? nav.querySelector('.slide-next') : null;
    var counter = nav ? nav.querySelector('.slide-counter') : null;
    if (!btns.length && !slides.length) return;

    /* Querformat beim Drucken nur im Slide-Modus (per @page kann keine Klasse
       selektiert werden -> Style-Element dynamisch setzen). */
    var printStyle = document.createElement('style');
    document.head.appendChild(printStyle);
    function updatePrintStyle() {
        printStyle.textContent = html.classList.contains('mode-slides')
            ? '@media print{@page{size:A4 landscape;margin:1cm 1.4cm}}'
            : '';
    }

    /* Der Inhalt scrollt in .page-scroll (Seitenrahmen), nicht im Fenster. */
    var pageScroll = document.querySelector('.page-scroll');
    var current = 0;
    function multi() { return slides.length > 1; }

    function showSlide(i, byUser) {
        if (!slides.length) return;
        current = Math.max(0, Math.min(i, slides.length - 1));
        slides.forEach(function (s, k) { s.classList.toggle('active', k === current); });
        if (counter) counter.textContent = (current + 1) + ' / ' + slides.length;
        if (prevBtn) prevBtn.disabled = current === 0;
        if (nextBtn) nextBtn.disabled = current === slides.length - 1;
        if (html.classList.contains('mode-slides') && pageScroll) pageScroll.scrollTop = 0;
        /* Vom Benutzer angesteuerte Folie in der Adresse festhalten (#slide-N, ohne
           neuen Verlaufseintrag): ueberlebt Neuladen und wird beim Sprachwechsel
           (i18n.js, __currentSlide) an die andere Sprachfassung weitergereicht. */
        if (byUser) {
            try { history.replaceState(history.state, '', location.pathname + location.search + '#slide-' + (current + 1)); } catch (e) {}
        }
    }

    /* Nummer (1-basiert) der Folie, die der Leser gerade vor sich hat: im
       Slide-Modus die aktive, in der Dokumentansicht die oberste im Sichtfenster.
       0 = nicht bestimmbar. Genutzt vom Sprachumschalter in i18n.js. */
    function currentSlide() {
        if (!slides.length) return 0;
        if (html.classList.contains('mode-slides')) return current + 1;
        var limit = (window.innerHeight || 800) * 0.35, best = 1;
        for (var k = 0; k < slides.length; k++) {
            if (slides[k].getBoundingClientRect().top <= limit) best = k + 1; else break;
        }
        return best;
    }
    window.__currentSlide = currentSlide;

    function setMode(slidesOn) {
        html.classList.toggle('mode-slides', slidesOn);
        html.classList.toggle('has-multi', slidesOn && multi());
        btns.forEach(function (b) {
            b.setAttribute('aria-pressed',
                (b.getAttribute('data-view') === 'slides') === slidesOn ? 'true' : 'false');
        });
        try { localStorage.setItem('viewMode', slidesOn ? 'slides' : 'doc'); } catch (e) {}
        updatePrintStyle();
        if (slidesOn) showSlide(current);
        /* Ansicht hat sich geaendert -> alle Links neu dekorieren (view mitfuehren)
           und die eigene URL synchron halten, damit die Ansicht global erhalten bleibt. */
        if (window.__propagateState) window.__propagateState();
        if (window.__syncUrl) window.__syncUrl();
    }

    /* Folie N in der Dokumentansicht an den oberen Rand holen (ohne die
       Gleitanimation von scroll-behavior:smooth; scroll-padding-top beachtet). */
    function scrollToSlide(n) {
        var el = slides[n - 1];
        if (!el) return;
        try { el.scrollIntoView({ behavior: 'instant', block: 'start' }); } catch (e) { el.scrollIntoView(); }
    }
    function setSlideHash(n) {
        try {
            history.replaceState(history.state, '', location.pathname + location.search + (n > 1 ? '#slide-' + n : ''));
        } catch (e) {}
    }

    /* Ansicht wechseln und dabei auf derselben Folie bleiben: Dokument -> Folien
       zeigt die Folie, die oben im Sichtfenster stand; Folien -> Dokument scrollt
       zur zuletzt gezeigten Folie. Die Position landet als #slide-N in der Adresse. */
    btns.forEach(function (b) {
        b.addEventListener('click', function () {
            var toSlides = b.getAttribute('data-view') === 'slides';
            if (toSlides === html.classList.contains('mode-slides')) return;
            var n = currentSlide() || 1;
            setMode(toSlides);
            if (toSlides) {
                showSlide(n - 1, true);
            } else {
                scrollToSlide(n);
                setSlideHash(n);
            }
        });
    });
    if (prevBtn) prevBtn.addEventListener('click', function () { showSlide(current - 1, true); });
    if (nextBtn) nextBtn.addEventListener('click', function () { showSlide(current + 1, true); });

    document.addEventListener('keydown', function (e) {
        if (!html.classList.contains('mode-slides')) return;
        if (e.target && /^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName)) return;
        if (e.key === 'ArrowRight' || e.key === 'PageDown')      { e.preventDefault(); showSlide(current + 1, true); }
        else if (e.key === 'ArrowLeft' || e.key === 'PageUp')    { e.preventDefault(); showSlide(current - 1, true); }
    });

    /* Sprung-Links (TOC/Anker): die Folie mit dem Ziel aktivieren. */
    function slideOf(el) {
        while (el && el !== document.body) {
            if (el.classList && el.classList.contains('slide')) return el;
            el = el.parentNode;
        }
        return null;
    }
    function goToHash(ev) {
        if (!html.classList.contains('mode-slides')) return;
        var id = decodeURIComponent((location.hash || '').slice(1));
        if (!id) {
            /* Zurueck im Verlauf auf den Eintrag ohne Sprungmarke: das ist die erste
               Folie (mit dem Inhaltsverzeichnis), von der aus gesprungen wurde. */
            if (ev) showSlide(0);
            return;
        }
        var el = document.getElementById(id);
        var sl = el && slideOf(el);
        if (sl) {
            var idx = slides.indexOf(sl);
            if (idx >= 0) { showSlide(idx); if (el.scrollIntoView) el.scrollIntoView(); }
        } else if (/^slide-\d+$/.test(id) && slides.length) {
            /* #slide-N jenseits der letzten Folie (die andere Sprachfassung hat
               mehr Folien): auf der letzten Folie bleiben statt am Anfang. */
            showSlide(slides.length - 1);
        }
    }
    window.addEventListener('hashchange', goToHash);

    /* Initialzustand (mode-slides evtl. schon durch das Kopf-Skript gesetzt). */
    setMode(html.classList.contains('mode-slides'));
    goToHash();

    /* #slide-N in der Dokumentansicht: der Browser springt zwar beim Laden zum
       Anker, doch Bilder und MathJax verschieben das Layout danach noch. Deshalb
       nach dem Laden (und nach dem Formelsatz) noch einmal zur Folie scrollen. */
    function settleSlideHash() {
        var m = /^#slide-(\d+)$/.exec(location.hash || '');
        if (!m || html.classList.contains('mode-slides')) return;
        /* Kommt der Leser ueber Zurueck/Vor, gilt die dort gemerkte genaue Position. */
        if (window.__restorePageScroll && window.__restorePageScroll()) return;
        var el = document.getElementById('slide-' + m[1]) || slides[slides.length - 1];
        if (el && el.scrollIntoView) el.scrollIntoView();
    }
    window.addEventListener('load', function () {
        var p = window.MathJax && MathJax.startup && MathJax.startup.promise;
        if (p && p.then) p.then(settleSlideHash, settleSlideHash); else settleSlideHash();
    });

    /* Dokumentansicht: die oberste sichtbare Folie beim Scrollen als #slide-N in
       der Adresse mitfuehren (ohne Verlaufseintrag). So behalten Neuladen,
       kopierte Links und der Sprachwechsel die Position. Ein Sprung ueber einen
       Ueberschriften-Anker (#abschnitt) wird erst ueberschrieben, wenn danach
       weitergescrollt wird. */
    var scrollTimer = null, lastAnchorJump = 0;
    window.addEventListener('hashchange', function () { lastAnchorJump = Date.now(); });
    (pageScroll || window).addEventListener('scroll', function () {
        if (html.classList.contains('mode-slides') || !slides.length) return;
        clearTimeout(scrollTimer);
        scrollTimer = setTimeout(function () {
            if (Date.now() - lastAnchorJump < 1500) return;
            var n = currentSlide();
            var want = n > 1 ? '#slide-' + n : '';
            var cur = location.hash || '';
            if (cur !== want && (cur === '' || /^#slide-\d+$/.test(cur) || Date.now() - lastAnchorJump >= 1500)) setSlideHash(n);
        }, 250);
    }, { passive: true });
}());
</script>
<#if (content.math!"false") == "true">
<#-- LaTeX/Mathe: nur auf Seiten mit math=true. MathJax ist lokal gebuendelt
     (assets/js/tex-svg.js, SVG-Ausgabe -> keine externen Fonts, kein CDN).
     Delimiter: $...$ (inline) und $$...$$ (abgesetzt); \(...\)/\[...\] wuerden
     durch das Backslash-Escaping zerstoert. Den Inhalt von $...$ schuetzt die
     Build-Klasse InlineMath beim Staging vor Flexmark (Emphasis durch _ und *,
     Backslash-Escapes wie \{). Zusaetzlich werden ```math-Codebloecke
     (verbatim, damit markdown-sicher) in abgesetzte Formeln umgewandelt. -->
<script>
(function () {
    // Zeilenumbrueche: MathJax ignoriert "\\" auf oberster Ebene einer Formel
    // (nur in Umgebungen wie aligned/cases/array ist es ein Umbruch). Ein
    // ```math-Block mit solchen "\\" wird deshalb in \begin{aligned} ...
    // \end{aligned} gepackt: jede Zeile linksbuendig (&), Einrueckungen per
    // \qquad bleiben erhalten. Bloecke, die selbst mit \begin{ anfangen, bleiben
    // unveraendert.
    function breakLines(tex) {
        if (/^\s*\\begin\{/.test(tex)) return tex;
        var depth = 0, lines = [], cur = '', i;
        for (i = 0; i < tex.length; i++) {
            if (tex.charAt(i) === '\\') {
                if (tex.substr(i, 7) === '\\begin{') depth++;
                else if (tex.substr(i, 5) === '\\end{') depth--;
                else if (depth === 0 && tex.charAt(i + 1) === '\\') { lines.push(cur); cur = ''; i++; continue; }
                cur += tex.substr(i, 2); i++; continue;   // Escape-Paar (\\, \{, ...) zusammenhalten
            }
            cur += tex.charAt(i);
        }
        lines.push(cur);
        lines = lines.filter(function (l) { return l.trim() !== ''; });
        if (lines.length < 2) return tex;
        return '\\begin{aligned}' + lines.map(function (l) { return '&' + l.trim(); }).join(' \\\\ ') + '\\end{aligned}';
    }
    document.querySelectorAll('pre > code.language-math').forEach(function (code) {
        var div = document.createElement('div');
        div.className = 'math-block';
        div.textContent = '$$' + breakLines(code.textContent.replace(/\n+$/, '')) + '$$';
        code.parentNode.replaceWith(div);
    });
    window.MathJax = {
        tex: { inlineMath: [['$', '$']], displayMath: [['$$', '$$']], processEscapes: true },
        options: { skipHtmlTags: ['script', 'noscript', 'style', 'textarea', 'pre', 'code'] },
        // mtextInheritFont: \text{...}, \textsf{...} usw. in der Schrift der Seite
        // setzen - mit echter Unterschneidung und Umlauten (MathJax setzt Text
        // sonst Buchstabe fuer Buchstabe aus seinen eigenen Glyphen, ohne Kerning).
        svg: { fontCache: 'global', mtextInheritFont: true },
        // \textsf{...} (z.B. Relationen- und Attributnamen) in Latin Modern Sans
        // statt in der Seitenschrift: gut vom Fliesstext unterscheidbar, aber mit
        // echtem Kerning und Umlauten. Die Schrift wird vor dem Setzen geladen,
        // damit MathJax die Breiten mit ihr misst (sonst Luecken/Ueberlappungen).
        startup: {
            pageReady: function () {
                MathJax.startup.output.font.cssFontMap['sans-serif'] = ['"LM Sans", sans-serif', false, false];
                var ready = document.fonts ? document.fonts.load('1em "LM Sans"') : Promise.resolve();
                return ready.catch(function () {}).then(function () { return MathJax.startup.defaultPageReady(); });
            }
        }
    };
}());
</script>
<script src="${content.rootpath}js/tex-svg.js" id="MathJax-script" async></script>
</#if>
<#-- Quiz zur Selbstkontrolle (```quiz, siehe page.ftl) nur auf Seiten laden, die eins haben. -->
<#if (hasQuiz!false)>
<script src="${content.rootpath}js/quiz.js?v=${.now?long?c}"></script>
</#if>
<#-- SQL-Bloecke (```sql-db/```sql-query, siehe page.ftl): nur dann das kleine
     Steuerskript laden. PGlite selbst (js/pglite/, einige MB) holt sqlrun.js erst,
     wenn jemand einen SQL-Editor benutzt. -->
<#if (hasSql!false)>
<script src="${content.rootpath}js/sqlrun.js?v=${.now?long?c}"></script>
</#if>
<#-- Interaktive Demos (```demo, siehe page.ftl): demo.js laedt die Skripte der
     Demos nach und startet sie. Nur auf Seiten, die eine Demo haben. -->
<#if (hasDemo!false)>
<script src="${content.rootpath}js/demo.js?v=${.now?long?c}"></script>
</#if>
<#-- Klausurrelevanz der Abschnitte: jede Vorlesung bekommt vom Bau eine kleine
     Datei exam-data.js neben ihre Sprachordner (ExamRelevance.java) - mit den
     Angaben oder mit null. Nur wenn es Angaben gibt, wird js/exam.js geholt, das
     die Ueberschriften kennzeichnet. Im lokalen Bearbeitungsmodus (ExamEditServer)
     kommt exam.js in jedem Fall dazu. -->
<#if isLecture>
<script src="../exam-data.js?v=${.now?long?c}"></script>
<script>
if (window.EXAM_DATA) {
    (function () {
        var s = document.createElement('script');
        s.src = '${content.rootpath}js/exam.js?v=${.now?long?c}';
        document.body.appendChild(s);
    }());
}
</script>
</#if>
<#-- Zweiter Druckknopf "Mit Lösungen drucken" auf Seiten mit Quiz oder SQL-Editoren.
     Standardmaessig AUS; erst printSolutions=true in meta.properties (site-weit
     oder je Vorlesung) schaltet ihn ein - sonst kaemen Studierende mit einem Klick
     an alle Loesungen. -->
<#if ((content.printSolutions!"false") == "true") && ((hasQuiz!false) || (hasSql!false))>
<script src="${content.rootpath}js/print-solutions.js?v=${.now?long?c}"></script>
</#if>
<#-- Karten (Leaflet, lokal gebuendelt) nur auf Seiten laden, die eine haben.
     page.ftl setzt hasMap, wenn es einen ```map-Block umgewandelt hat. -->
<#if (hasMap!false)>
<script src="${content.rootpath}js/leaflet.js"></script>
<script src="${content.rootpath}js/map.js?v=${.now?long?c}"></script>
</#if>
<#-- Syntax-Highlighting (highlight.js, lokal gebuendelt). Nur Codebloecke mit
     Sprachangabe (```java, ```sql, ```python …) werden eingefaerbt; schlichte
     Beispielbloecke ohne Sprache bleiben unberuehrt. Laeuft nach der Mathe-
     Umwandlung, sodass ```math-Bloecke bereits entfernt sind. -->
<script src="${content.rootpath}js/highlight.min.js"></script>
<script>
(function () {
    if (!window.hljs) return;
    document.querySelectorAll('pre code[class*="language-"]').forEach(function (el) {
        if (el.classList.contains('language-math')) return;
        try { hljs.highlightElement(el); } catch (e) {}
    });
}());
</script>
</body>
</html>
