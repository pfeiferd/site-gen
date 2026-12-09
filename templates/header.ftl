<#assign isLecture = (content.navgroup)?? && content.navgroup == "docs" />
<#-- documentOnly (aus <lecture>/meta.properties): keine Slides-Ansicht anbieten;
     Anzeige und Druck erfolgen ausschliesslich in der Dokumentansicht. -->
<#assign documentOnly = isLecture && (content.documentOnly!"false") == "true" />
<#-- Abschaltbare Bedienelemente (aus meta.properties, site-weit oder je Vorlesung).
     Alle drei sind standardmaessig eingeschaltet; erst "false" blendet aus:
       showViewSwitch    - Umschalter Dokument/Slides (rechts oben)
       showFullscreen    - Vollbildknopf (rechts oben)
       showHeaderToggle  - Pfeil zum Ein-/Ausklappen der Kopfzeile -->
<#assign showViewSwitch   = (content.showViewSwitch!"true") != "false" />
<#assign showFullscreen   = (content.showFullscreen!"true") != "false" />
<#assign showHeaderToggle = (content.showHeaderToggle!"true") != "false" />
<#-- showThemeToggle=false: kein Nachtmodus - der Mond-Knopf entfaellt, und die
     Seite bleibt hell, auch bei dunkler Systemeinstellung oder ?theme=dark. -->
<#assign showThemeToggle  = (content.showThemeToggle!"true") != "false" />
<#assign curLecture = content.lecture!"" />
<#assign curLang = content.lang!"de" />
<#assign uiLangs = ["de", "en"] />

<#-- Oberflaechentext aus dem Woerterbuch DIESER Seite (content/site_<lang>.properties
     und <seite>_<lang>.properties, von MetaMerge in jede Seite gemerged; dieselbe
     Tabelle, die footer.ftl als window.I18N ausgibt).

     Damit steht die Beschriftung der Site schon im ausgelieferten HTML. Stuende
     dort nur die Template-Vorgabe, saehe man beim Seitenaufbau kurz diese und
     danach - wenn i18n.js laeuft - den Begriff der Site: ein Flackern
     ("Unterlagen" -> "Menue"). i18n.js bleibt unangetastet, es braucht das
     Woerterbuch weiter fuer den Sprachwechsel im Browser; die data-i18n*-
     Markierungen bleiben deshalb ebenfalls stehen. Fehlt ein Schluessel, gilt
     wie dort die Vorgabe aus dem Template.

     Das Ergebnis ist fuer HTML maskiert - taugt also fuer Text UND Attributwerte. -->
<#function ui key default>
    <#local table = (curLang == "en")?then((content.i18nEn)!{}, (content.i18nDe)!{}) />
    <#return ((table[key])!default)?html />
</#function>

<#-- Site-weite Metadaten (aus content/meta.properties, von MetaMerge in jede Seite gemerged). -->
<#assign lecturerName    = (content.lecturerName)!"" />
<#assign lecturerUrl     = (content.lecturerUrl)!"" />
<#assign lecturerUrlEn   = (content.lecturerUrlEn)!lecturerUrl />
<#assign universityName  = (content.universityName)!"" />
<#assign universityNameEn= (content.universityNameEn)!universityName />
<#assign universityUrl   = (content.universityUrl)!"" />
<#assign universityUrlEn = (content.universityUrlEn)!universityUrl />
<#assign universityLogo  = (content.universityLogo)!"hhn-logo.png" />
<#assign universityLogoEn= (content.universityLogoEn)!universityLogo />
<#assign facultyName     = (content.facultyName)!"" />
<#assign facultyNameEn   = (content.facultyNameEn)!facultyName />
<#assign facultyUrl      = (content.facultyUrl)!"" />
<#assign facultyUrlEn    = (content.facultyUrlEn)!facultyUrl />
<#-- "|" im Namen markiert die Umbruchstelle im Logo: -> <br>; sonst Leerzeichen. -->
<#assign facultyNameFlat   = facultyName?replace("|", " ") />
<#assign facultyNameEnFlat = facultyNameEn?replace("|", " ") />
<#assign facultyLogoDe     = facultyName?replace("|", "<br>") />
<#assign facultyLogoEn     = facultyNameEn?replace("|", "<br>") />

<#-- Rendert den Inhalt als Link, wenn eine URL gesetzt ist; sonst als reinen Text
     (bzw. als <span> mit Klasse). Mit urlEn wird ein sprachabhaengiges Ziel gesetzt
     (data-href-en, das i18n.js beim Sprachwechsel aktiviert). -->
<#macro linked url class="" urlEn=""><#if url?has_content><a<#if class?has_content> class="${class}"</#if> href="${url}"<#if urlEn?has_content && urlEn != url> data-href-en="${urlEn}"</#if> target="_blank" rel="noopener"><#nested></a><#else><#if class?has_content><span class="${class}"><#nested></span><#else><#nested></#if></#if></#macro>

<#-- Anzeigetitel aus dem Slug ableiten ("maschinelles-lernen" -> "Maschinelles Lernen"),
     sofern keine explizite lectureTitle-Angabe vorliegt. -->
<#function slugToTitle slug>
    <#assign t = "">
    <#list slug?split("-") as p><#assign t = t + p?cap_first><#if !p?is_last><#assign t = t + " "></#if></#list>
    <#return t>
</#function>

<#-- Welche Sprachen (de/en) gibt es fuer eine Vorlesung? -->
<#function lectureLangs slug>
    <#assign ls = [] />
    <#list published_pages as pg>
        <#if (pg.navgroup!"") == "docs" && (pg.lecture!"") == slug && !ls?seq_contains(pg.lang!"de")>
            <#assign ls = ls + [pg.lang!"de"] />
        </#if>
    </#list>
    <#return ls>
</#function>

<#-- Einstiegsseite (kleinste navorder) einer Vorlesung in einer Sprache; "" falls keine. -->
<#function lectureEntry slug lang>
    <#assign best = "" />
    <#assign bestOrder = 9999 />
    <#list published_pages as pg>
        <#if (pg.navgroup!"") == "docs" && (pg.lecture!"") == slug && (pg.lang!"de") == lang>
            <#assign ord = (pg.navorder!"99")?number />
            <#if best == "" || ord < bestOrder>
                <#assign best = pg.uri />
                <#assign bestOrder = ord />
            </#if>
        </#if>
    </#list>
    <#return best>
</#function>

<#-- Ziel des Sprachumschalters: gespiegelte Seite in <lang>, sonst Einstieg dieser
     Sprache, sonst die aktuelle Seite (Fallback = vorhandener Ordner). -->
<#function langTarget lang>
    <#if lang == curLang || !(content.uri??)><#return content.uri!"" /></#if>
    <#-- Den Sprachordner im Pfad austauschen. Er steht entweder in der Mitte
         ("<lecture>/de/seite.html") oder - wenn die Vorlesung direkt unter
         content/ liegt - ganz am Anfang ("de/seite.html"). -->
    <#assign uri = content.uri />
    <#if uri?starts_with(curLang + "/")>
        <#assign mirror = lang + uri?substring(curLang?length) />
    <#else>
        <#assign mirror = uri?replace("/" + curLang + "/", "/" + lang + "/") />
    </#if>
    <#-- Nur eine echte Spiegelseite zaehlt: greift keine der Ersetzungen, ist
         mirror die Seite selbst - die waere kein Sprachwechsel. -->
    <#if mirror != uri>
        <#list published_pages as pg>
            <#if pg.uri == mirror><#return mirror /></#if>
        </#list>
    </#if>
    <#-- Zweiter Versuch: dieselbe Seite unter anderem Dateinamen. Die
         Sprachfassungen duerfen eigene, uebersetzte Dateinamen tragen
         ("en/about-us.md" neben "de/ueber-uns.md"); zugeordnet werden sie dann
         ueber navorder. Das ist ohnehin je Seite vergeben, steuert die
         Reihenfolge im Menue und ist damit der natuerliche Schluessel - eine
         zusaetzliche Angabe im Frontmatter braucht es nicht. -->
    <#list published_pages as pg>
        <#if (pg.navgroup!"") == "docs" && (pg.lecture!"") == curLecture
             && (pg.lang!"de") == lang
             && (pg.navorder!"99")?number == (content.navorder!"99")?number>
            <#return pg.uri />
        </#if>
    </#list>
    <#assign e = lectureEntry(curLecture, lang) />
    <#return e?has_content?then(e, content.uri!"") />
</#function>

<#-- lectureTitle einer Vorlesung in einer Sprache (kommt aus <lang>/meta.properties).
     Gibt es die Vorlesung nicht auf Englisch, liefert lectureTitleEn (etwa in
     de/meta.properties) wenigstens den englischen Titel fuer Kacheln und Kopfzeile.
     Leerstring, falls es keinen Titel in dieser Sprache gibt. -->
<#function lectureTitleFor slug lang>
    <#list published_pages as pg>
        <#if (pg.navgroup!"") == "docs" && (pg.lecture!"") == slug && (pg.lang!"de") == lang && (pg.lectureTitle!"")?has_content>
            <#return pg.lectureTitle />
        </#if>
    </#list>
    <#if lang == "en">
        <#list published_pages as pg>
            <#if (pg.navgroup!"") == "docs" && (pg.lecture!"") == slug && (pg.lectureTitleEn!"")?has_content>
                <#return pg.lectureTitleEn />
            </#if>
        </#list>
    </#if>
    <#return "" />
</#function>

<#-- Vorlesungen ermitteln; der Titel je Sprache stammt aus den Sprachordnern. -->
<#assign lectures = [] />
<#assign seenSlugs = [] />
<#list ["de", "any"] as pass>
<#list published_pages?sort_by("navorder") as pg>
    <#if (pg.navgroup!"") == "docs" && (pg.lecture!"")?has_content && !seenSlugs?seq_contains(pg.lecture)
         && (pass == "any" || (pg.lang!"de") == "de")>
        <#assign seenSlugs = seenSlugs + [pg.lecture] />
        <#assign deT = lectureTitleFor(pg.lecture, "de") />
        <#assign enT = lectureTitleFor(pg.lecture, "en") />
        <#assign deEntry = lectureEntry(pg.lecture, "de") />
        <#assign enEntry = lectureEntry(pg.lecture, "en") />
        <#assign entryDe = deEntry?has_content?then(deEntry, enEntry?has_content?then(enEntry, pg.uri)) />
        <#assign entryEn = enEntry?has_content?then(enEntry, entryDe) />
        <#assign lectures = lectures + [{
            "slug":    pg.lecture,
            "title":   deT?has_content?then(deT, enT?has_content?then(enT, slugToTitle(pg.lecture))),
            "titleEn": enT?has_content?then(enT, deT?has_content?then(deT, slugToTitle(pg.lecture))),
            "icon":    pg.lectureIcon!"",
            "order":   ((pg.lectureOrder!"50")?trim?number)?string("000"),
            "sidebarTitle": pg.sidebarTitle!"",
            "entry":   entryDe,
            "entryEn": entryEn
        }] />
    </#if>
</#list>
</#list>
<#-- Reihenfolge: lectureOrder (Zahl, Standard 50; kleiner = weiter vorn), bei
     Gleichstand alphabetisch nach Titel (sort_by sortiert stabil). -->
<#assign lectures = lectures?sort_by("title")?sort_by("order") />

<#-- Titel der aktuellen Vorlesung in beiden Sprachen (fuer die Umschaltung). -->
<#assign curTitle = slugToTitle(curLecture) />
<#assign curTitleEn = curTitle />
<#list lectures as lec><#if lec.slug == curLecture>
    <#assign curTitle = lec.title />
    <#assign curTitleEn = lec.titleEn />
</#if></#list>
<#assign curIcon  = content.lectureIcon!"" />

<#-- Hauptnavigation in der Kopfzeile: Seiten mit "topnav=<Reihenfolge>" im
     Frontmatter. Eine Firmensite hat so neben dem Seitenmenue eine obere
     Leiste (Home, Neues, Kontakt, Impressum ...); diese Seiten stehen dann
     NICHT mehr im Seitenmenue. Ohne solche Seiten bleibt alles wie bisher:
     der feste "Start"-Knopf, der zur Startseite fuehrt. Die Leiste zeigt nur
     Seiten der aktuellen Sprache - Seiten ohne Sprachordner (Startseite) immer. -->
<#assign topPages = [] />
<#list published_pages as pg>
    <#if (pg.topnav!"")?has_content && ((pg.lang!"") == "" || (pg.lang!"de") == curLang)>
        <#assign topPages = topPages + [pg] />
    </#if>
</#list>
<#assign topPages = topPages?sort_by("topnav") />

<#-- Ueberschrift des Seitenmenues: sidebarTitle aus den meta.properties
     (je Bereich verschieden, z. B. "Produktinfo" und "Dokumentation"); ohne
     Angabe wie bisher der site-weite Oberflaechentext sidebar.lecture. -->
<#assign sidebarTitle = (content.sidebarTitle)!"" />

<#-- Themen der aktuellen Vorlesung (nur in der aktuellen Sprache) fuer die Seitenleiste.
     Seiten der Hauptnavigation (topnav) bleiben aussen vor. -->
<#macro lectureNav>
    <#assign navPages = [] />
    <#list published_pages as pg>
        <#if (pg.navgroup!"") == "docs" && (pg.lecture!"") == curLecture && (pg.lang!"de") == curLang
             && !(pg.topnav!"")?has_content>
            <#assign navPages = navPages + [pg] />
        </#if>
    </#list>
    <#list navPages?sort_by("navorder") as pg>
        <#-- navheading=<Text> im Frontmatter: eine Zwischenueberschrift VOR dem
             Eintrag dieser Seite - gliedert ein langes Seitenmenue in Gruppen
             ("Web-Ansicht", "Planer-Client"). Ohne den Schluessel wie bisher. -->
        <#if (pg.navheading!"")?has_content>
        <li class="nav-heading">${pg.navheading?html}</li>
        </#if>
        <li>
            <a href="${content.rootpath}${pg.uri}"
               <#if content.uri == pg.uri>class="active"</#if>>${pg.navlabel!pg.title}</a>
        </li>
    </#list>
</#macro>
<!DOCTYPE html>
<html lang="${curLang}">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <#-- Interne Seite (neverDeploy=true): Sie entsteht nur im lokalen Build. Die Marke
         erlaubt es einem Auslieferungs-Workflow, eine Site abzulehnen, in die doch eine
         solche Seite geraten ist (grep nach name="never-deploy"). -->
    <#if (content.neverDeploy)?? && content.neverDeploy == "true">
    <meta name="never-deploy" content="true">
    <meta name="robots" content="noindex, nofollow">
    </#if>
    <#-- Beschreibung fuer Suchmaschinen: siteDescription aus content/meta.properties.
         Ohne Angabe der bisherige feste Text, damit sich an bestehenden Sites
         nichts aendert. -->
    <meta name="description" content="${((content.siteDescription)!"Vorlesungsunterlagen – Hochschule Heilbronn, Fakultät Informatik")?html}">
    <#-- Titel der Registerkarte: "<Seite> – <Vorlesung> · <Site>".
         <Site> kommt aus siteTitle (content/meta.properties); ohne Angabe steht
         dort der Name des Traegers. Traegt die Site denselben Namen wie die
         Vorlesung - typisch, wenn eine Site AUS einer Vorlesung besteht -,
         entfaellt der Vorlesungsteil, sonst stuende er doppelt da. -->
    <#assign siteTitle = (content.siteTitle)!universityName />
    <#assign titleTail = [] />
    <#if isLecture && curTitle?has_content && !siteTitle?starts_with(curTitle)>
        <#assign titleTail = titleTail + [curTitle] />
    </#if>
    <#if siteTitle?has_content><#assign titleTail = titleTail + [siteTitle] /></#if>
    <title><#if (content.title)??>${content.title}<#if (titleTail?size > 0)> – </#if></#if>${titleTail?join(" · ")}</title>
    <link rel="icon" type="image/x-icon" href="${content.rootpath}images/favicon.ico">
    <link rel="icon" type="image/png" sizes="32x32" href="${content.rootpath}images/favicon.png">
    <#-- Rubik wird LOKAL ausgeliefert (assets/fonts, Regeln in css/fonts.css).
         Ein <link> auf fonts.googleapis.com wuerde bei jedem Seitenaufruf die
         IP-Adresse der Besucher an Google uebertragen - in Deutschland ein
         bekanntes Abmahnrisiko. So kommt die Site ohne Drittanbieter aus. -->
    <link rel="stylesheet" href="${content.rootpath}css/fonts.css?v=${.now?long?c}">
    <link rel="stylesheet" href="${content.rootpath}css/highlight.css?v=${.now?long?c}">
    <link rel="stylesheet" href="${content.rootpath}css/leaflet.css?v=${.now?long?c}">
    <link rel="stylesheet" href="${content.rootpath}css/style.css?v=${.now?long?c}">
    <#-- Stilschicht der einzelnen Site (content/style.css). Steht bewusst als
         letztes, damit sie das Basis-Stylesheet ueberschreiben kann. -->
    <link rel="stylesheet" href="${content.rootpath}css/site.css?v=${.now?long?c}">
    <script>
    /* Zustand VOR dem Rendern setzen (kein Umschalt-Flackern). Regel fuer alle
       Zustaende gleich: URL-Parameter schlaegt gespeicherte Wahl schlaegt Vorgabe.
       Speicher- und URL-Zugriffe sind EINZELN abgesichert - faellt der Speicher
       aus (privates Fenster, blockierte Site-Daten, file://), darf das nicht den
       Rest des Skripts mitreissen; sonst kippt die Seite z. B. trotz ?theme=dark
       zurueck auf hell. */
    (function(){var d=document.documentElement;
    function P(n){try{return new URLSearchParams(location.search).get(n);}catch(e){return null;}}
    function S(k){try{return localStorage.getItem(k);}catch(e){return null;}}
    function W(k,v){try{localStorage.setItem(k,v);}catch(e){}}

    // Seitenleiste ein-/ausgeklappt: 'sb' (c/e) > gespeicherter Zustand.
    var sb=P('sb');
    if(sb!=='c'&&sb!=='e')sb=(S('navCollapsed')==='1')?'c':'e';
    if(sb==='c')d.classList.add('nav-collapsed');
<#if showHeaderToggle>
    // Kopfbereich ein-/ausgeklappt: 'hd' (c/e) > gespeicherter Zustand.
    // Ohne Umschalter (showHeaderToggle=false) entfaellt das: die Kopfzeile bleibt
    // immer ausgeklappt, sonst waere sie nicht mehr aufzuklappen.
    var hd=P('hd');
    if(hd!=='c'&&hd!=='e')hd=(S('headerCollapsed')==='1')?'c':'e';
    if(hd==='c')d.classList.add('header-collapsed');
</#if>
    // Nachtmodus: 'theme' > gespeicherte Wahl > Systemeinstellung. Die
    // Systemeinstellung wird NICHT gespeichert, damit sie weiter wirkt, solange
    // nicht ausdruecklich umgeschaltet wurde. data-theme-chosen merkt sich, ob
    // die Anzeige ausdruecklich gewaehlt wurde - nur dann wandert 'theme' als
    // Parameter an die Links weiter (siehe i18n.js).
<#if showThemeToggle>
    var tq=P('theme'),T=null,chosen=false;
    if(tq==='dark'||tq==='light'){T=tq;chosen=true;W('theme',T);}
    else{T=S('theme');
      if(T==='dark'||T==='light')chosen=true;
      else{var mq=false;try{mq=window.matchMedia&&window.matchMedia('(prefers-color-scheme: dark)').matches;}catch(e){}
        T=mq?'dark':'light';}}
    d.setAttribute('data-theme',T);
    if(chosen)d.setAttribute('data-theme-chosen','1');
<#else>
    // Kein Nachtmodus auf dieser Site (showThemeToggle=false): immer hell.
    d.setAttribute('data-theme','light');
</#if>

    var isLecture=<#if isLecture>true<#else>false</#if>;
    var documentOnly=<#if documentOnly>true<#else>false</#if>;
    // Ansicht (Dokument/Slides): 'view' > gespeicherte Wahl.
    // documentOnly-Vorlesungen kennen keinen Slide-Modus -> immer Dokumentansicht.
    if(isLecture && !documentOnly){
      // Merker fuer i18n.js: diese Seite kennt beide Ansichten und fuehrt den
      // Parameter 'view' mit - auch dann, wenn der Umschalter ausgeblendet ist.
      d.classList.add('has-views');
      var vq=P('view');
      if(vq==='slides'||vq==='doc')W('viewMode',vq);
      if(vq==='slides'||(vq!=='doc'&&S('viewMode')==='slides'))d.classList.add('mode-slides');
    }
    // Klausurrelevanz (js/exam.js): die Kennzeichnung laesst sich fuer die ganze
    // Vorlesung aus- und einblenden - 'exam' (on/off) > gespeicherte Wahl, Vorgabe an.
    // Hier schon gesetzt, damit beim Laden nichts aufblitzt; am Inhalt aendert es nichts.
    if(isLecture){
      var eq=P('exam');
      if(eq==='on'||eq==='off')W('examMarks',eq);
      if(eq==='off'||(eq!=='on'&&S('examMarks')==='off'))d.classList.add('exam-quiet');
    }
    var curLecture='${curLecture?js_string}';
    if(isLecture && curLecture)W('currentLecture',curLecture);

    // Oberflaechensprache: 'lang' > gespeicherte Wahl > Inhaltssprache der Seite.
    // Setzt data-lang (aktiver Button rein per CSS) und haelt die Wahl fest.
    var lp=P('lang');
    var L=(lp==='de'||lp==='en')?lp:(S('lang')||d.getAttribute('lang')||'de');
    d.setAttribute('data-lang',L);d.setAttribute('lang',L);W('lang',L);
    })();
    </script>
</head>
<body>

<#-- Seitenmenue nur, wenn es Eintraege hat: Seiten der aktuellen Vorlesung in
     der aktuellen Sprache ohne topnav (dieselbe Auswahl wie in lectureNav) oder
     der Fuss mit Links in andere Bereiche. Eine Site, deren Seiten alle im
     Top-Menue stehen, bekommt so gar keine Seitenleiste. -->
<#assign sidebarPages = [] />
<#list published_pages as pg>
    <#if (pg.navgroup!"") == "docs" && (pg.lecture!"") == curLecture && (pg.lang!"de") == curLang
         && !(pg.topnav!"")?has_content>
        <#assign sidebarPages = sidebarPages + [pg] />
    </#if>
</#list>
<#assign hasSidebar = isLecture && (sidebarPages?size gt 0 || (content.sidebarLectureLinks!"false") == "true") />

<header class="site-header<#if hasSidebar> with-sidebar</#if>">
    <div class="header-inner">
        <#-- Kopfbereich ein-/ausklappen - Gegenstueck zum Seitenleisten-Umschalter.
             Steht links neben dem Logo und bleibt als einziges Element der
             Kopfzeile stehen, wenn diese eingeklappt ist.
             Per showHeaderToggle=false abschaltbar. -->
        <#if showHeaderToggle>
        <div class="header-toggle-bar" title="${ui('header.toggle', 'Kopfbereich ein- oder ausklappen')}" data-i18n-title="header.toggle">
            <button type="button" class="header-toggle" aria-label="${ui('header.toggle', 'Kopfbereich ein- oder ausklappen')}" aria-expanded="true" data-i18n-aria="header.toggle">
                <span class="header-toggle-arrow" aria-hidden="true"><svg class="header-toggle-icon header-toggle-collapse" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="17 11 12 6 7 11"/><polyline points="17 18 12 13 7 18"/></svg><svg class="header-toggle-icon header-toggle-expand" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="7 13 12 18 17 13"/><polyline points="7 6 12 11 17 6"/></svg></span>
            </button>
        </div>
        </#if>
        <div class="logo">
            <#-- universityLogo= (leer) in meta.properties: keine Bildmarke, der Name
                 steht als Text - fuer Sites ohne Logo (ein leeres src ergaebe ein
                 kaputtes Bildsymbol). -->
            <#if universityLogo?has_content>
            <#-- universityLogoWithName=true: Bildmarke UND Name nebeneinander (fuer
                 ein Symbol ohne Schriftzug); sonst nur das Bild wie bisher. -->
            <@linked url=universityUrl urlEn=universityUrlEn class="logo-link"><img class="logo-img" src="${content.rootpath}images/${universityLogo}" alt="${universityName?html}"<#if universityLogoEn != universityLogo> data-src-en="${content.rootpath}images/${universityLogoEn}"</#if>><#if (content.universityLogoWithName!"false") == "true"><span class="logo-text" data-i18n-de="${universityName?html}" data-i18n-en="${universityNameEn?html}">${universityName?html}</span></#if></@linked>
            <#else>
            <@linked url=universityUrl urlEn=universityUrlEn class="logo-link"><span class="logo-text" data-i18n-de="${universityName?html}" data-i18n-en="${universityNameEn?html}">${universityName?html}</span></@linked>
            </#if>
            <@linked url=facultyUrl urlEn=facultyUrlEn class="logo-sub"><span data-i18n-en-html="${facultyLogoEn}">${facultyLogoDe}</span></@linked>
        </div>
        <nav class="main-nav" aria-label="Hauptnavigation">
            <ul>
                <#if (topPages?size > 0)>
                <#list topPages as pg>
                <li>
                    <#-- navicon=<datei> im Frontmatter: Symbol aus images/ vor dem Text,
                         wie beim festen Start-Knopf (aperture.svg). -->
                    <a href="${content.rootpath}${pg.uri}"
                       <#if (content.uri!"") == pg.uri>class="active"</#if>><#if (pg.navicon!"")?has_content><img class="main-nav-icon" src="${content.rootpath}images/${pg.navicon}" alt=""></#if>${(pg.navlabel!pg.title)?html}</a>
                </li>
                </#list>
                <#else>
                <li>
                    <a href="${content.rootpath}index.html"
                       <#if (content.uri!"") == "index.html">class="active"</#if>><img class="main-nav-icon" src="${content.rootpath}images/aperture.svg" alt=""><span data-i18n="nav.start">${ui('nav.start', 'Start')}</span></a>
                </li>
                </#if>
            </ul>
        </nav>
        <div class="print-search-group">
            <form class="header-search" id="header-search-form" action="${content.rootpath}search.html" method="get">
                <#if isLecture><input type="hidden" name="lecture" value="${curLecture}"></#if>
                <input type="text" id="header-search-input" name="q" placeholder="${ui('search.ph', 'Suchen...')}" aria-label="${ui('search.aria', 'Suche')}" data-i18n-placeholder="search.ph" data-i18n-aria="search.aria">
                <button type="submit" aria-label="${ui('search.submit', 'Suchen')}" data-i18n-aria="search.submit">
                    <img src="${content.rootpath}images/search.svg" alt="Suchen" class="search-icon">
                </button>
            </form>
            <#-- Umschalter Dokument/Slides; per showViewSwitch=false abschaltbar
                 (die Ansicht selbst bleibt dann bei der zuletzt gewaehlten). -->
            <#if isLecture && !documentOnly && showViewSwitch>
            <div class="view-switch" role="group" aria-label="${ui('view.group', 'Ansicht umschalten')}" data-i18n-aria="view.group">
                <button type="button" class="view-switch-btn" data-view="doc" aria-pressed="true" aria-label="${ui('view.doc.aria', 'Dokumentansicht')}" title="${ui('view.doc.title', 'Dokument')}" data-i18n-aria="view.doc.aria" data-i18n-title="view.doc.title">
                    <img class="view-switch-icon" src="${content.rootpath}images/book-open.svg" alt=""><span class="view-switch-label">Dokument</span>
                </button>
                <button type="button" class="view-switch-btn" data-view="slides" aria-pressed="false" aria-label="${ui('view.slides.aria', 'Foliensatz (Slides)')}" title="${ui('view.slides.title', 'Slides')}" data-i18n-aria="view.slides.aria" data-i18n-title="view.slides.title">
                    <img class="view-switch-icon" src="${content.rootpath}images/square.svg" alt=""><span class="view-switch-label">Slides</span>
                </button>
            </div>
            </#if>
            <#assign curLangsAvail = isLecture?then(lectureLangs(curLecture), []) />
            <div class="lang-switch" role="group" aria-label="${ui('lang.group', 'Sprache wählen')}" data-i18n-aria="lang.group">
                <#list uiLangs as lg>
                    <#assign lgTarget = isLecture?then(langTarget(lg), (content.uri)!"") />
                    <#assign lgNav = isLecture && curLangsAvail?seq_contains(lg) && lgTarget != ((content.uri)!"") />
                    <button type="button" class="lang-switch-btn" data-lang="${lg}" data-href="${content.rootpath}${lgTarget}" data-nav="${lgNav?c}">${lg?upper_case}</button>
                </#list>
            </div>
            <a class="nav-print" href="#"
               onclick="window.print(); return false;"
               aria-label="${ui('print.aria', 'Seite drucken')}" title="${ui('print.title', 'Drucken')}" data-i18n-aria="print.aria" data-i18n-title="print.title">
                <img src="${content.rootpath}images/printer.svg" alt="" class="nav-icon"><span class="nav-label">Drucken</span>
            </a>
            <#-- Vollbild (Fullscreen-API): blendet die Browser-Oberflaeche aus
                 (Tabs, Adresszeile). Steht links neben dem Nachtmodus, damit
                 dieser ganz rechts bleibt. Per showFullscreen=false abschaltbar. -->
            <#if showFullscreen>
            <button type="button" class="fullscreen-toggle" aria-label="${ui('fullscreen.toggle', 'Vollbild umschalten')}" title="${ui('fullscreen.toggle', 'Vollbild')}" aria-pressed="false" data-i18n-aria="fullscreen.toggle" data-i18n-title="fullscreen.toggle">
                <span class="fullscreen-toggle-icons" aria-hidden="true"><svg class="fullscreen-toggle-icon fullscreen-toggle-enter" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M8 3H5a2 2 0 0 0-2 2v3m18 0V5a2 2 0 0 0-2-2h-3m0 18h3a2 2 0 0 0 2-2v-3M3 16v3a2 2 0 0 0 2 2h3"/></svg><svg class="fullscreen-toggle-icon fullscreen-toggle-exit" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M8 3v3a2 2 0 0 1-2 2H3m18 0h-3a2 2 0 0 1-2-2V3m0 18v-3a2 2 0 0 1 2-2h3M3 16h3a2 2 0 0 1 2 2v3"/></svg></span>
            </button>
            </#if>
            <#-- Nachtmodus ganz rechts. Mond = "auf dunkel umschalten",
                 Sonne = "zurueck auf hell" (Feather-Icons, wie die uebrigen).
                 Per showThemeToggle=false abschaltbar. -->
            <#if showThemeToggle>
            <button type="button" class="theme-toggle" aria-label="${ui('theme.toggle', 'Nachtmodus umschalten')}" title="${ui('theme.toggle', 'Nachtmodus')}" aria-pressed="false" data-i18n-aria="theme.toggle" data-i18n-title="theme.toggle">
                <span class="theme-toggle-icons" aria-hidden="true"><svg class="theme-toggle-icon theme-toggle-moon" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg><svg class="theme-toggle-icon theme-toggle-sun" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg></span>
            </button>
            </#if>
        </div>
    </div>
</header>

<#-- Seitenrahmen: body ist eine Spalte in Fensterhoehe aus Kopfzeile, diesem
     Scrollbereich und Fusszeile (style.css, "SEITENRAHMEN"). Nur dieser Bereich
     scrollt; seine Hoehe verteilt der Browser selbst - kein Skript rechnet
     Kopf- oder Fusshoehe um. tabindex macht ihn fokussierbar, damit die
     Tastatur (Pfeile, Bild auf/ab, Leertaste) den Inhalt scrollt. -->
<div class="page-scroll" tabindex="-1">
<div class="page-wrapper">
    <#if hasSidebar>
    <div class="sidebar-col">
    <aside class="sidebar-nav" aria-label="Navigation">
        <div class="nav-header" title="${ui('sidebar.toggle', 'Navigation ein- oder ausklappen')}" data-i18n-title="sidebar.toggle">
            <button type="button" class="nav-toggle" aria-label="${ui('sidebar.toggle', 'Navigation ein- oder ausklappen')}" aria-expanded="true" data-i18n-aria="sidebar.toggle">
                <span class="nav-toggle-arrow" aria-hidden="true"><svg class="nav-toggle-icon nav-toggle-collapse" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="11 17 6 12 11 7"/><polyline points="18 17 13 12 18 7"/></svg><svg class="nav-toggle-icon nav-toggle-expand" xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="13 17 18 12 13 7"/><polyline points="6 17 11 12 6 7"/></svg></span>
            </button>
            <div class="product-label">
                <#if curIcon?has_content><img class="product-icon" src="images/${curIcon}" alt=""></#if>
                <#if sidebarTitle?has_content>
                <#-- Fester Titel des Bereichs - ohne data-i18n, sonst setzte i18n.js
                     beim Laden den site-weiten Text darueber. -->
                <span class="product-label-text">${sidebarTitle?html}</span>
                <span class="product-label-vert">${sidebarTitle?html}</span>
                <#else>
                <span class="product-label-text" data-i18n="sidebar.lecture">${ui('sidebar.lecture', 'Unterlagen')}</span>
                <span class="product-label-vert" data-i18n="sidebar.lecture">${ui('sidebar.lecture', 'Unterlagen')}</span>
                </#if>
            </div>
        </div>
        <div class="nav-scroll">
            <nav aria-label="${ui('sidebar.topics', 'Vorlesungsthemen')}" data-i18n-aria="sidebar.topics">
                <ul><@lectureNav/></ul>
            </nav>
        </div>
        <#-- Fuss des Seitenmenues: Links in die anderen Bereiche der Site
             (sidebarLectureLinks=true in meta.properties). Beschriftet mit
             deren sidebarTitle, sonst dem Vorlesungstitel; der Bereich in der
             Site-Wurzel bekommt einen Pfeil zurueck, jeder andere einen nach
             vorn. Ohne den Schluessel fehlt der Block - wie bisher. -->
        <#if (content.sidebarLectureLinks!"false") == "true">
        <#assign otherLectures = [] />
        <#list lectures as lec><#if lec.slug != curLecture><#assign otherLectures = otherLectures + [lec] /></#if></#list>
        <#if (otherLectures?size > 0)>
        <div class="nav-foot">
            <nav aria-label="${ui('sidebar.other', 'Weitere Bereiche')}" data-i18n-aria="sidebar.other">
                <ul>
                    <#list otherLectures as lec>
                    <#assign otherEntry = (curLang == "en")?then(lec.entryEn, lec.entry) />
                    <#assign otherLabel = lec.sidebarTitle?has_content?then(lec.sidebarTitle, (curLang == "en")?then(lec.titleEn, lec.title)) />
                    <li class="nav-other">
                        <a href="${content.rootpath}${otherEntry}"><#if otherEntry?starts_with(curLang + "/") || otherEntry?starts_with("de/")><span class="nav-cta-arrow" aria-hidden="true">&#171;</span> ${otherLabel?html}<#else>${otherLabel?html} <span class="nav-cta-arrow" aria-hidden="true">&#187;</span></#if></a>
                    </li>
                    </#list>
                </ul>
            </nav>
        </div>
        </#if>
        </#if>
    </aside>
    </div>
    </#if>

    <main class="main-content">
        <div class="print-header">
            <#-- Druckkopf: printHeader aus content/meta.properties; ohne Angabe der
                 bisherige feste Text. -->
            <span class="print-logo-text"><#if isLecture>${curTitle} – </#if>${((content.printHeader)!"Fakultät Informatik, HS Heilbronn")?html}</span>
        </div>
