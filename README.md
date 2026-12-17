# Lecture Notes – Heilbronn University, Faculty of Computer Science

A static, bilingual (DE/EN) website for lecture notes, generated with
[JBake](https://jbake.org/). Each lecture consists of Markdown files that can be shown
either as a **document** (continuous text) or as a **slide deck**. PlantUML diagrams and
LaTeX formulas are typeset locally – without any external services. TikZ and pgfplots
figures are compiled at build time with an installed LaTeX.

> **Authoring content?** How to *write* a lecture (Markdown, images, diagrams, formulas)
> is demonstrated by the lecture **"Tutorial: Authoring a Lecture"** included in the project,
> using live examples. This README describes the **technical and configurational** aspects
> of the system.

## Table of contents

- [Requirements](#requirements)
- [Building and viewing](#building-and-viewing)
- [A content repository of its own](#a-content-repository-of-its-own)
- [Project layout](#project-layout)
- [The build pipeline](#the-build-pipeline)
- [Configuration](#configuration)
  - [Location of the content folder (`content.dir`)](#location-of-the-content-folder-contentdir)
  - [Site-wide metadata (`content/meta.properties`)](#site-wide-metadata-contentmetaproperties)
  - [Front matter of a page](#front-matter-of-a-page)
  - [Lectures and the meta.properties cascade](#lectures-and-the-metaproperties-cascade)
    - [One lecture without a lecture folder](#one-lecture-without-a-lecture-folder)
  - [Visibility: `publish`](#visibility-publish)
  - [Document-only lectures (`documentOnly`)](#document-only-lectures-documentonly)
  - [Printing with solutions (`printSolutions`)](#printing-with-solutions-printsolutions)
  - [Header controls (`showViewSwitch`, `showFullscreen`, `showHeaderToggle`, `showThemeToggle`)](#header-controls-showviewswitch-showfullscreen-showheadertoggle-showthemetoggle)
  - [Internationalization (i18n)](#internationalization-i18n)
  - [Interface state in the URL](#interface-state-in-the-url)
  - [Images](#images)
    - [Image gallery (`gallery` blocks)](#image-gallery-gallery-blocks)
  - [Site-specific styles (`content/style.css`)](#site-specific-styles-contentstylecss)
  - [Automatic values (date, copyright)](#automatic-values-date-copyright)
  - [Enabling LaTeX/formulas (`math`)](#enabling-latexformulas-math)
  - [TikZ and pgfplots figures (`tikz` blocks)](#tikz-and-pgfplots-figures-tikz-blocks)
  - [Bibliographies (`bibliography`, `citationStyle`)](#bibliographies-bibliography-citationstyle)
  - [Maps (`map` blocks)](#maps-map-blocks)
  - [Interactive demos (`demo` blocks)](#interactive-demos-demo-blocks)
  - [Exam relevance of sections](#exam-relevance-of-sections)
  - [Smooth scrolling](#smooth-scrolling)
  - [Syntax highlighting](#syntax-highlighting)
- [License](#license)

## Requirements

- **JDK 17** or newer
- **Maven 3.8+**

All further dependencies (JBake, PlantUML, MathJax) are provided via Maven or bundled
locally – **no** internet connection is required at runtime.

Recommended: **Graphviz** (`dot`) for PlantUML layouts (`brew install graphviz`,
`sudo apt-get install graphviz`). It is found via `GRAPHVIZ_DOT`, the `PATH` or the usual
install locations. Without it PlantUML falls back to its built-in Smetana layout, which
works but lays out less carefully and omits e.g. the reading-direction triangles of
association names. `PLANTUML_LAYOUT=smetana` forces Smetana.
With Graphviz, lines are drawn as straight segments with corners (`skinparam linetype polyline`)
instead of curves; a diagram that sets its own `skinparam linetype` keeps it.

Optional: a **TeX Live** installation with `latex`, `tikz`, `pgfplots`, `preview` and
`dvisvgm`, only if the content uses `` ```tikz `` blocks (see
[TikZ and pgfplots figures](#tikz-and-pgfplots-figures-tikz-blocks)). On Debian/Ubuntu:

```bash
sudo apt-get install --no-install-recommends texlive-pictures preview-latex-style cm-super dvisvgm
```

## Building and viewing

```bash
mvn clean package
```

The result is placed in `target/website/`. To view it, open `target/website/index.html`
directly in the browser – no web server is needed; navigation, search, formulas and diagrams
all work from the file system.

Two things need a server:

- **Interactive SQL blocks** – browsers do not load WebAssembly modules over `file://`. Any
  static server will do, e.g. `cd target/website && python3 -m http.server 8080`, then open
  `http://localhost:8080`.
- **Editing the exam relevance** – `mvn exec:exec@exam-edit` starts the local editing server
  (see [Exam relevance of sections](#exam-relevance-of-sections)); it serves the built site,
  SQL blocks included.

## A content repository of its own

Engine and content can live in separate repositories: this project brings `pom.xml`, `src/`,
`templates/`, `assets/` and `jbake.properties`, the other one only its `content/` folder. Two
ways to build such a repo, and they can be used side by side:

**In CI (GitHub Actions).** Copy `content-repo.github-workflow.yml` from this repository into
the content repo as `.github/workflows/pages.yml` and check the `env:` block – `ENGINE_REPO`
(where this engine lives), `ENGINE_REF` (pin it to a tag for reproducible builds) and
`CONTENT_DIR`. The workflow checks out both repositories, builds with `-Dcontent.dir` pointing
at the content repo and `-Dsite.dir` at a folder of its own, and publishes that as GitHub
Pages. Two things are set once in the content repo: **Settings > Pages > Source: GitHub
Actions**, and – only if this engine repository is private – a token with read access for the
second checkout step.

Note the difference to this project’s own `.github/workflows/pages.yml`: that one builds
**this** repository – engine plus the tutorial – and publishes it as the engine’s demo site.

**In CI (GitLab).** A content repo that lives on a GitLab instance uses
`content-repo.gitlab-ci.yml` the same way (copy it there as `.gitlab-ci.yml`). It clones this
engine **from GitHub** – `ENGINE_URL`, `ENGINE_REF` – so the code base stays in one place; the
runner only needs to reach github.com, and as long as the engine repository is public the clone
needs no credentials. For a private engine, put a token into a masked CI/CD variable and use it
in the clone URL, as the comment at the top of the file describes.

`.gitlab-ci.yml` in this repository is the leftover pipeline for building the engine itself on a
GitLab instance; on GitHub that job is done by `.github/workflows/pages.yml`.

**Locally.** A small `pom.xml` in the content repo can drive the engine, so that `mvn package`
works there as usual. It binds the engine's steps to the plugins directly, without a nested
Maven run: `sourceDirectory` and `resources` point at `<engine>/src/main`, the compiler plugin
builds the tools into the content repo's `target/classes`, an `exec` execution runs
`de.hshn.lectures.build.PlantumlPreprocessor` with the project classpath and the arguments
`<here>/content <engine>/target <here>/target/website <engine>`, and the JBake Maven plugin
bakes with `inputDirectory=<engine>` and `outputDirectory=<here>/target/website`. The three
runtime dependencies (PlantUML, citeproc-java, CSL locales) are repeated in that pom with the
versions from this one. Keep the engine directory configurable (`-Dengine.dir=…`) and clear
`target/website` before the run, since JBake does not wipe its output. Staging stays in
`<engine>/target` because JBake resolves `content.folder` and `asset.folder` relative to the
engine. The sites of the *Deutsche Borreliose-Gesellschaft* and *Progotec GmbH* are built that
way.

Whichever route: everything the pages load must be **committed**. Assets added later – a
bundled library, marker images, a `content/data/*.json` – are new files, and `git commit -a`
does not pick those up. They are the usual reason why something works locally and stays empty
on Pages.

## Project layout

```
content/                     source content (Markdown, images, configuration)
  meta.properties            site-wide metadata (lecturer, university, faculty …)
  site_de/en.properties      interface texts (menu, buttons …) per language
  index.md, search.md        landing page (unpublished here, see below) and search
  images/                    site-wide images (logo, favicon …)
  data/                      data sets for the browser (e.g. map pins, *.json)
  literatur.bib              BibTeX file of the tutorial's "References" page
  tikz-preamble.tex          LaTeX preamble for ```tikz blocks (optional, cascades)
  common/images/             images shared by all languages of the lecture
  de/  en/                   one folder per language of the lecture
    meta.properties          lectureTitle per language
    index.md                 entry topic (lowest navorder) – serves /de/ and /en/
    *.md                     the further topics (slides)
    images/                  language-specific images (optional)
  <lecture>/                 further lectures keep a folder of their own:
    meta.properties          lecture metadata (icon, slug …)
    common/images/
    de/  en/                 … same structure as above
templates/                   FreeMarker templates (header, page, footer)
assets/                      generic UI files (CSS, JS, UI icons)
  js/tex-svg.js              locally bundled MathJax (formula typesetting)
  js/highlight.min.js        locally bundled highlight.js (syntax highlighting)
  css/highlight.css          colour scheme for syntax highlighting
  js/lunr.min.js             full-text search
  js/leaflet.js, css/leaflet.css   locally bundled Leaflet (maps)
  js/quiz.js                 self-check quizzes (```quiz), loaded only on pages with a quiz
  js/demo.js                 interactive demos (```demo), loaded only on pages with one
  js/exam.js                 exam relevance of sections: marking, filter and the check boxes of the editing mode
  js/sqlrun.js               SQL editors (```sql-db, ```sql-query), loaded only on pages with one
  js/print-solutions.js      second print button "print with solutions" (only with printSolutions=true)
  js/pglite/                 locally bundled PGlite 0.5.16 (PostgreSQL as WebAssembly, Apache-2.0);
                             fetched by sqlrun.js only when a reader uses an SQL editor
src/main/java/de/hshn/lectures/build/   the build tools (see below)
src/main/resources/csl/      bundled citation styles (CSL)
jbake.properties             JBake configuration
pom.xml                      Maven build
.github/workflows/pages.yml  pipeline of THIS repo (engine + tutorial → GitHub Pages)
content-repo.github-workflow.yml   template for a content repo (copy it there as
                             .github/workflows/pages.yml)
content-repo.gitlab-ci.yml   the same for a content repo on a GitLab instance
                             (clones this engine from GitHub)
.gitlab-ci.yml               leftover: building the engine itself on GitLab
target/website/              generated website (build output)
```

**Core principle:** `assets/` holds exclusively *generic* building blocks (CSS, JS, UI
icons). Everything **content-related** – texts, translations, images, the university logo
and the favicon – lives under `content/` and is copied into place during the build.

## The build pipeline

The build runs in the Maven `package` phase. First the shade plugin produces an executable
JAR containing the build tools, then the exec plugin runs their entry point, and finally
JBake bakes the website. The tools (package `de.hshn.lectures.build`) run **before** JBake
and partly write directly into `target/website/` – JBake does not wipe its output directory,
so these files survive the bake.

| Tool | Purpose |
|------|---------|
| `PlantumlPreprocessor` | Entry point; renders `` ```plantuml `` blocks and `*.puml` files to SVGs under `target/website/images/plantuml/` using Graphviz if installed, otherwise the built-in **Smetana** layout. Unchanged diagrams are skipped via SHA-256. Then invokes `TikzPreprocessor`, `MetaMerge`, `ImageCascade`, `IndexRedirects`, `DataBundle` and `AssetStrip`. |
| `TikzPreprocessor` | Renders `` ```tikz `` blocks and `*.tikz` files to SVGs under `target/website/images/tikz/` by running an **installed** `latex` (DVI) and `dvisvgm` (`--no-fonts`: glyphs become paths). Same naming convention and SHA-256 skipping as PlantUML; scratch files under `target/tikz-work/`. Without a TeX installation it writes placeholder SVGs and warns; a figure that does not compile fails the build with the LaTeX log excerpt. |
| `FencedBlocks` | Finds the fenced code blocks of one language the way the Markdown parser does (fence length, indentation, nesting), so that the preprocessors and `page.ftl` number the same blocks – a `` ```` `` block that merely *shows* a `` ```tikz `` example is not a figure. |
| `MetaMerge` | Merges the `meta.properties` cascade into each `.md`'s front matter and writes the result to `target/staged-content/` (JBake's actual source folder). Evaluates `publish`, fills in a missing `date`, builds the i18n tables, and has `Bibliography` format citations. |
| `Bibliography` | Turns `[@key]` citations and a `[BIB]` line into HTML while a page is staged: reads the `.bib` file(s) named by `bibliography`, formats them with **citeproc-java** in the CSL style `citationStyle` and the page's language. Code blocks and inline code are left alone. |
| `ImageCascade` | Materializes images according to the cascade (see below) into `target/website/`. |
| `IndexRedirects` | Writes the `index.html` files for folder URLs – `/<lecture>/<lang>/`, `/<lecture>/`, and the site root when no start page is baked – so that they land on the lecture's entry topic instead of a "Not Found". Where one entry point serves several languages, the redirect keeps the reader's chosen language (`meta refresh` to the primary language without JavaScript). Nothing is written where the entry topic is itself called `index.md`: the real page already sits there. |
| `DataBundle` | Publishes `content/data/*.json` as `data/*.js` (`window.MAPDATA`), so that maps and other data-driven pages work without a runtime fetch (and therefore under `file://` too). |
| `AssetStrip` | Stages `assets/` into `target/staged-assets/` and strips the comments from the engine's own **stylesheets** on the way – JBake publishes that copy (`asset.folder` in `jbake.properties`). The sources keep their documentation; visitors download about 7 KiB less after compression. Everything else is copied byte for byte: imported libraries (Leaflet, lunr, highlight.js, MathJax) with their licence headers, our own **scripts** (telling a comment from a regular expression needs a real JavaScript scanner, and about 4 KiB compressed is not worth that), and any stylesheet not listed in `AssetStrip.OWN` – forgetting one costs bytes, never correctness. CSS is safe to scan in a few lines: a comment can only hide inside a string, and `/*!` licence headers are kept. |
| `TextIO` | UTF-8-tolerant reading (with an ISO-8859-1 fallback), so that accented characters in configuration and content files never break the build. |

## Configuration

### Location of the content folder (`content.dir`)

The location of the source content folder is centrally configurable via a Maven property in
`pom.xml` and is passed as an argument to the build tools:

```xml
<properties>
    <content.dir>${project.basedir}/content</content.dir>
</properties>
```

Override it without editing `pom.xml`:

```bash
mvn clean package -Dcontent.dir=/path/to/my/content
```

A second property decides where the finished site goes:

```bash
mvn clean package -Dcontent.dir=/path/to/my/content -Dsite.dir=/path/to/my/target/website
```

`site.dir` defaults to `target/website` of *this* project. A content project that drives the
engine sets it to a directory of its own – otherwise its site would overwrite the one the
engine builds from its own content. Staging (`target/staged-content`) and the build tools’
scratch files deliberately stay in the engine’s `target/`, because JBake resolves its source
folder relative to the engine project.

The exec plugin passes three paths to the `main` method: the content dir, the Maven build
directory (`${project.build.directory}`, usually `target`) and the site dir.

### Site-wide metadata (`content/meta.properties`)

These values are merged into **every** page and are available in the templates as
`content.<key>`. An empty `*Url` makes the corresponding name or logo render as plain text
without a hyperlink. All values are UTF-8 capable.

| Key | Meaning |
|-----|---------|
| `lecturerName`, `lecturerUrl`, `lecturerUrlEn` | lecturer's name in the footer + (language-dependent) link. Several lecturers: separate the names with `\|` and list their profile URLs in the same order, also `\|`-separated – each name gets its own link (a missing URL leaves that name as plain text). Usually set per lecture in `content/<lecture>/meta.properties`. |
| `universityName`, `universityNameEn` | university name (footer) |
| `universityUrl`, `universityUrlEn` | target of the logo in the top left |
| `universityLogo`, `universityLogoEn` | logo file (in `content/images/`) per language; empty = no image, the name is shown as text |
| `universityLogoWithName` | `true` shows the name as text next to the logo image – for a symbol without lettering |
| `facultyName`, `facultyNameEn` | faculty name; a `|` marks the line-break point in the logo (→ `<br>`) |
| `facultyUrl`, `facultyUrlEn` | target of the faculty name |
| `footerOrg` | one organisation in the footer instead of the lecturer – faculty, university chain. Printed verbatim, so the closing full stop (“… e.V.”) belongs into the value. |
| `siteTitle` | what closes the browser tab’s title, after page and lecture name (default: `universityName`). A site named like its single lecture drops the duplicate lecture part. |
| `mapTiles`, `mapAttribution` | tile server and credit for all maps of the site (see [Maps](#maps-map-blocks)) |
| `siteDescription` | text of `<meta name="description">` (default: the lecture-notes wording of this project) |
| `printHeader` | text of the print header after the lecture title (default: "Fakultät Informatik, HS Heilbronn") |

External links automatically open in a new tab (`target="_blank"`).

### Front matter of a page

Every `.md` starts with its front matter: `key=value` lines such as `title`, `navorder` or
`publish`. Two notations are accepted, and both may be mixed within one site:

```markdown
<!--
title=Transactions
navorder=06
publish=true
-->
# Transactions
```

```markdown
title=Transactions
navorder=06
publish=true
~~~~~~
# Transactions
```

The **HTML comment** (first example) is recommended: Markdown viewers, editor plugins and the
GitHub/GitLab preview hide it, so the file stays plain, well-rendered Markdown. It counts as
front matter only if `<!--` and `-->` stand on lines of their own, the comment is the first
non-blank content of the file, and every non-blank line in between is a `key=value` pair or a
`#` comment – any other leading HTML comment stays part of the page.

The **JBake notation** (second example: the lines up to `~~~~~~`) still works unchanged.
Internally the build always hands JBake the second form.

### Internal pages (`neverDeploy`)

A page with `neverDeploy=true` in its front matter is **internal** - e.g. a sample solution
that the authors want to read in the generated site but that must not reach the students:

```markdown
<!--
title=Solution 1
navorder=09
neverDeploy=true
-->
```

- In a **local build** the page is generated like any other. It shows a red banner
  ("Interne Seite"), and its HTML carries the marker `<meta name="never-deploy" content="true">`
  (so does the search page, which contains the text of all pages).
- In a **build for delivery** the page is left out exactly as if it had `publish=false`: no
  HTML, no menu entry, not in the search. Its PlantUML and TikZ diagrams are left out as well. A build counts as a delivery build if the environment
  variable `SITE_DEPLOY` is `true`, or - when `SITE_DEPLOY` is not set - if it runs in a CI
  system (`CI=true`, set by GitHub Actions, GitLab CI and most others themselves).
  `SITE_DEPLOY=false` forces a local-style build even in CI.
- As a second line of defence a delivery workflow should refuse a site that contains the
  marker, in case it was built somewhere else:

  ```bash
  if grep -rl --include='*.html' 'name="never-deploy"' target/website; then
    echo "Internal pages (neverDeploy) in the site - not delivering."; exit 1
  fi
  ```

`neverDeploy=true` in a `meta.properties` marks all pages of that folder and below. If it is the `meta.properties` of a whole lecture (or of a static app), a delivery build leaves nothing of that lecture in the site: no pages, no redirecting `index.html`, no images, diagrams, demos or exam data - not even the folder, so its name does not show.

### Lectures and the meta.properties cascade

Recurring metadata is not repeated in every `.md` but stored in `meta.properties` files.
During the build, a page's front matter results from the cascade (increasing precedence):

1. `content/meta.properties` (site-wide)
2. `content/<lecture>/meta.properties` (e.g. `navgroup=docs`, `lecture=<slug>`, `lectureIcon=…`)
3. `content/<lecture>/<lang>/meta.properties` (`lectureTitle` per language)

A lecture that exists only in German still gets an English title on the `[LECTURES]` tiles
and in the header if its `de/meta.properties` also sets `lectureTitleEn` (e.g.
`lectureTitleEn=Databases 1`). A real `en/meta.properties` with `lectureTitle` takes precedence.
4. the `.md`'s own front matter (wins)

The **language** is derived from the folder name (`de`/`en`) and does not need to be
maintained.

**Translated file names** are allowed: the language switch first looks for the mirror page
under the same name (`de/page.md` → `en/page.md`) and, failing that, for the page of the
target language with the same `navorder`. So `en/about-us.md` is found as the counterpart of
`de/ueber-uns.md` without any extra front matter – `navorder` is unique per page anyway and
already orders the menu. A page with no counterpart falls back to that language's entry page.
`index.md` should keep its name in every language, since it is the entry page. A topic page therefore only needs `title` and `navorder` in its front matter.

#### One lecture without a lecture folder

A site that carries a single lecture can drop the `<lecture>` level and put `de/`, `en/` and
`common/` **directly under `content/`** – the demo content in this repository is laid out that
way. The pages are then served from `/de/…` and `/en/…` instead of `/<lecture>/de/…`, and the
middle step of the cascade collapses into the site-wide file:

```
content/
  meta.properties            site-wide metadata + navgroup, lecture, lectureIcon
  common/images/
  de/  en/
    meta.properties          lectureTitle per language
    index.md                 entry topic – serves /de/ and /en/ directly
    *.md                     the further topics
```

Everything else stays as it is – the image cascade, the folder redirects, sidebar, search and
the `[LECTURES]` tiles all work the same. Four things are worth knowing:

- `navgroup`, `lecture` and `lectureIcon` now sit in the **site-wide** `meta.properties`, so they
  reach every page. That is harmless for `index.md` and `search.md` (their own `navgroup` in the
  front matter wins) and for further lectures in their own folder (they override `lecture` and
  `lectureIcon`), but keys meant for one lecture only are better placed in `de/meta.properties`
  and `en/meta.properties` – that is where the demo keeps its `show…` flags. Site-wide they would
  also apply to the search page and to any lecture added later in its own folder.
- **Name the entry topic `index.md`.** Then `/de/` and `/en/` serve that page directly instead of
  a redirect, and the topic keeps its place in the sidebar like any other. Its `navorder` still
  decides the order – the file name does not.
- **The site root.** With a published `content/index.md` the tile page stays the landing page.
  Unpublishing it (`publish=false` in its front matter, as in this repository) makes
  `IndexRedirects` write `/index.html` as a redirect into the lecture instead: a static page with
  `<meta http-equiv="refresh">`, whose script picks `de/` or `en/` by the reader's language. The
  **Start** button in the header then also leads back into the lecture, since it points at `/`.
  Note that the `[LECTURES]` tiles go away with the start page – further lectures are then only
  reachable by search or a direct link.
- Both layouts can be mixed: a lecture at the content root and further ones in their own folders
  next to it.

### Visibility: `publish`

The `publish` attribute (default `true`) controls whether a page is generated. `publish=false`
can appear in a `.md`'s front matter **or** in a `meta.properties` at any level; a `false` at a
higher level overrides the lower ones. An unpublished page appears neither in the output nor in
the menu/sidebar.

```properties
# content/<lecture>/meta.properties – hides the whole lecture
publish=false
```

A `meta.properties` can also switch off **single pages** of the folders below it, without
touching the pages themselves: `publish.<page>=false`, with the file name without `.md`. This
is handy for variants of a page that alternate – e.g. two versions of an exercise sheet, of
which only one is offered per term:

```properties
# content/<lecture>/meta.properties – offer variant 1, keep variant 2 in the repository
publish.aufgabe1v2=false
```

The start page is subject to the same rule: `publish=false` in `content/index.md` leaves the
site without a baked `index.html`, which is what turns the site root into a redirect into the
lecture – see [One lecture without a lecture folder](#one-lecture-without-a-lecture-folder).
That is how this repository is configured.

### Static HTML apps (`app=true`)

A top-level folder under `content/` whose `meta.properties` says `app=true` is a *static app*: it
is copied verbatim to `<output>/<folder>/` (by `ImageCascade`) instead of being treated as a
lecture – no templates, no menu, no search; Markdown inside it (a README) is not rendered. The
folder brings its own `index.html`, scripts and styles. Link it from a page like any other URL,
e.g. `[My app](/myapp/)`.

```properties
# content/myapp/meta.properties
app=true
# as for lectures: false keeps the folder out of the built site (default: published)
publish=true
```

`publish=false` in the site-wide `content/meta.properties` applies to apps as well. The
`meta.properties` itself is a control file and is not copied. A folder without `app=true` is not
published this way, even if it contains an `index.html`.

### Order of the lecture cards (`lectureOrder`)

The start page lists the lectures as cards, sorted alphabetically by title. To move a lecture,
set `lectureOrder` in its `meta.properties` – a number, default `50`; smaller numbers come first,
ties stay alphabetical.

```properties
# content/<lecture>/meta.properties – show this card last
lectureOrder=99
```

### Document-only lectures (`documentOnly`)

Every lecture page can be shown either as a continuous **document** or as a **slide deck**, and a
switch in the header toggles between the two. Setting `documentOnly=true` in a lecture's
`meta.properties` removes that switch: the lecture is then available **only** in the document view –
for both on-screen display and printing (the slide-per-page print layout is never used). The default
is `false`.

```properties
# content/<lecture>/meta.properties – no Slides view, document view only
documentOnly=true
```

### Checking SQL editors against a result table (`check: table`)

A ```` ```sql-query ```` block normally checks a reader's query against a hidden model solution
(`solution:`), which therefore ends up in the page's HTML. For exercises whose solution must not be
published, use `check: table` instead: the editor compares its last result table with the expected
result table directly before it (a `<details class="uebung-ergebnis">` containing a `<table>`).
Column names and column order do not matter; numbers compare numerically (`14.9` = `14.90`). Row
order is only checked with `order: on` – without it, any order is accepted, since SQL leaves it
undefined without `ORDER BY`. Such editors are hidden in print.

````markdown
<details class="uebung-ergebnis"><summary>Ergebnistabelle</summary><table>…</table></details>

```sql-query
db: rezepte
check: table
order: on
autocommit: off
-- Ihre Anfrage
```
````

### Printing with solutions (`printSolutions`)

On pages with a quiz (```` ```quiz ````) or SQL editors with a model solution
(```` ```sql-query ```` with `solution:`), the header can offer a second print button,
**“Print with solutions”** (printer with a tick). It prints the model solutions of the SQL
editors, the correct quiz options, the answers to input questions and the explanations – for a
handout. The normal print button always prints **without** solutions (a worksheet).

The button is **off by default**, since otherwise every reader gets all solutions with one click.
Switch it on site-wide in `content/meta.properties` or per lecture in
`content/<lecture>/meta.properties` (cascade as for every other key):

```properties
printSolutions=true
```

### Header controls (`showViewSwitch`, `showFullscreen`, `showHeaderToggle`, `showThemeToggle`)

Four controls of the header can be switched off individually. All four default to `true`;
only the literal value `false` hides the control. Like every other metadata key they follow the
cascade: in `content/meta.properties` they apply to the **whole site**, in a lecture's
`content/<lecture>/meta.properties` only to that lecture (and a single `.md`'s front matter can
still override them for one page).

| Key | Hides |
|-----|-------|
| `showViewSwitch` | the Document/Slides switch in the top right |
| `showFullscreen` | the fullscreen button in the top right |
| `showHeaderToggle` | the arrow in the top left that collapses/expands the header |
| `showThemeToggle` | the night-mode button – and night mode itself: the site stays light even with a dark system setting or `?theme=dark` |

```properties
# content/meta.properties – site-wide, or in content/<lecture>/meta.properties per lecture
showViewSwitch=false
showFullscreen=false
showHeaderToggle=false
```

Notes:

- `showViewSwitch=false` removes only the **control**; the page keeps whatever view is currently
  stored (or is requested via `?view=doc` / `?view=slides`), and the slide navigation keeps
  working in the slide view. Use [`documentOnly=true`](#document-only-lectures-documentonly) if a
  lecture should really be document-only – that hides the switch **and** pins the document view
  (including for printing).
- `showHeaderToggle=false` also means the header can no longer be collapsed: a stored or
  URL-supplied collapsed state (`?hd=c`) is ignored, so the header cannot get stuck in a state
  with no way back.
- The language switch, the search field and the sidebar toggle are not affected by the
  first three; they stay available.

### Top navigation (`topnav`) and the sidebar title (`sidebarTitle`)

The header carries a single **Start** button by default. A site that wants a top
navigation of its own – a company site with *Home, News, Contact, Imprint* beside the
sidebar – marks those pages in their front matter:

```
topnav=02
```

Pages with `topnav` appear in the header in that order (label: `navlabel`, else `title`;
`navicon=<file>` puts an icon from `images/` in front of the label, e.g. `aperture.svg` like
the fixed Start button) and are **left out of the sidebar**, so the two menus do not repeat
each other. The fixed
Start button goes away as soon as one page carries `topnav`; put it on the entry page
instead (`topnav=01` on `de/index.md`). Only pages of the current language are shown.
Sites without `topnav` pages are rendered exactly as before. A sidebar that would be
empty – every page of the area carries `topnav` and `sidebarLectureLinks` is off – is not
rendered at all, so a small site can live with the top navigation alone.

`sidebarTitle` in a `meta.properties` names the sidebar of that lecture ("Product info",
"Documentation") in place of the site-wide `sidebar.lecture` text; it follows the usual
cascade, so each lecture can carry its own.

`navheading=<text>` in a page's front matter puts a heading into the sidebar **before**
that page's entry – a long sidebar falls into groups ("Web view", "Planner client") without
any further structure in the content folder. Pages without the key are listed as before.

`sidebarLectureLinks=true` (site-wide, or per lecture) adds a foot to the sidebar with a
link into every *other* lecture of the site – labelled with its `sidebarTitle`, else its
title – so that a site with two areas (a product site and its documentation, say) can be
crossed without going back to the start page. The lecture at the content root is shown
with a back arrow («), any other with a forward arrow (»).

### Linked images and the lightbox

Every content image opens in the lightbox. If the image sits inside a link to an image
file – the classic gallery markup `<a href="full/shot.png"><img src="thumb.png">` – the
lightbox shows the **linked** file and the link itself is not followed, so the reader
stays on the page. Links to anything else (a PDF, a page) keep working as links.

### Internal links (`.md` → `.html`)

A cross-reference to another page may point at the **source** file:

```markdown
See the [donations page](spenden.md) and [this section](ueber-uns.md#mitgliedschaft).
```

`page.ftl` turns a relative `.md` target into the generated `.html` at build time, keeping
any fragment. Writing the source name means the link also works where the Markdown itself is
read – in an editor, in a diff, in a repository's file view – while the built site is
unchanged. Plain `.html` targets keep working, so this is optional.

Left untouched: anything carrying a scheme (`https:`, `mailto:`), bare fragments (`#top`) and
downloads under `files/` (which are not `.md` anyway).

### Section numbering (`headingNumbers`)

On content pages (`navgroup=docs`) the headings are numbered automatically – `1`, `1.1`,
`1.1.1` – by `page.ftl`. The page's **first** heading is left out (that is the page title),
and the levels are counted relative to the highest level that actually occurs, so a page
starting at `##` still begins at `1`. Headings down to `####` take part, which gives three levels below the
page title (chapter, section, subsection). The `[TOC]` lists the plain heading text without the
numbers.

Numbering suits a page that *is* an outline. A page that is a **list** – a news page whose
sections are individual items, say – reads badly as `1.1 03.08.2026: …`. Switch it off with

```
headingNumbers=false
```

in the page's front matter, or in a `meta.properties` for a whole folder or the whole site.
It follows the [usual cascade](#lectures-and-the-metaproperties-cascade), so a single page can
opt out of a site-wide setting and vice versa.

### Internationalization (i18n)

The interface can be switched independently of the content language (DE/EN, top right).
Translations live as properties files under `content/` (never under `assets/`):

| File | Content |
|------|---------|
| `content/site_de.properties`, `content/site_en.properties` | site-wide interface texts (menu, buttons, footer) |
| `content/<name>_de.properties`, `content/<name>_en.properties` | page-specific texts (e.g. `index_en.properties`) |
| `content/search_de.properties`, `content/search_en.properties` | search texts |

`MetaMerge` bundles these into a `window.I18N = { de: …, en: … }` table; `assets/js/i18n.js`
uses it to swap texts, titles and (language-dependent) links in the browser. If a translation
is missing, the German source value remains – so **switching to EN always works**, even for
lectures without English pages (the content then falls back to the available language).

The **German** table works the same way: a key in `site_de.properties` overrides the wording
built into the templates, so a site can rename interface terms without touching them. A site
about something other than lectures renames the sidebar heading like this:

```properties
# content/site_de.properties        # content/site_en.properties
sidebar.lecture=Menü              # sidebar.lecture=Menu
sidebar.topics=Seitenmenü         # sidebar.topics=Site menu
```

Keys that are not listed keep the template wording, so a partial file is fine.

The heading of an automatic table of contents (`[TOC]`) follows the page language
("Inhalt" / "Contents") and can be renamed with `toc.title` and `toc.aria` (the
`aria-label` of the list) in the same files.

### Interface state in the URL

Everything the reader switches is kept in the address, not only in the browser’s storage, and
is appended to every internal link (`assets/js/i18n.js`) so that it survives navigation:

| Parameter | Meaning |
|-----------|---------|
| `lang` | interface language, `de` or `en` |
| `sb` | sidebar, `e` (expanded) or `c` (collapsed) |
| `hd` | header, `e` or `c` – only where the header toggle exists |
| `view` | `doc` or `slides` – only on lecture pages that have both |
| `theme` | `light` or `dark` |

The rule is the same for all of them: the **URL parameter wins**, then the stored choice, then
the default. The script in the page head applies them before the first paint, so nothing
flickers, and each storage access is guarded on its own – where site data is blocked (private
window, `file://`) a `?theme=dark` still works instead of the page falling back to light.

`theme` is the one exception to always being appended: it travels only once the reader has
actually chosen an appearance (a click, or `?theme=` in the address). Without that choice the
system setting keeps deciding, and a single internal click does not silently pin it.

### Images

In the text, images are referenced by their file name only (`![alt](example.svg)`); an
`images/` prefix is **not** required – if a directory is missing, `page.ftl` adds `images/`
automatically during the build. `ImageCascade` resolves the actual location via a cascade
(later entries override earlier ones for equal names):

1. `content/images/` – site-wide
2. `content/<lecture>/common/images/` – all languages of the lecture
3. `content/<lecture>/<lang>/images/` – language-specific

For a lecture [without a lecture folder](#one-lecture-without-a-lecture-folder) the same
cascade applies one level up (`content/common/images/`, `content/<lang>/images/`).

In addition, `content/images/` is copied verbatim into the output root
`target/website/images/`. That is where site-wide, institution-specific content such as the
**logo** (`hhn-logo.png`, `hhn-logo-en.png`) and the **favicon** live – deliberately under
`content/`, not under `assets/`.

#### Alignment

An image that stands **alone in a paragraph** is a content image and is centred
automatically – `page.ftl` gives that paragraph the class `img-only`. An image that shares
its paragraph or list item with text (a flag icon in front of a link, say) stays in the text
flow and is left untouched, because centring would tear such a line apart.

To align a single image differently, end its **title** with `|left`, `|center` or `|right`:

```markdown
![A tick](zecke.png "A tick|left")
![A tick](zecke.png "|right")
```

The marker is removed from the title during the build (it must not end up in the tooltip);
if nothing is left of the title, the `title` attribute is dropped altogether. The image gets
the class `img-align-<pos>` and its paragraph `align-<pos>`, which the stylesheet turns into
`text-align`. Aligning the *paragraph* rather than the image means it also works for a linked
image (`[![alt](pic.png "|right")](file.pdf)`).

Because the marker is only evaluated for a standalone image, it has no effect on an image
inside a line of text – there it is merely stripped from the title.

Sites can override all of this without touching the engine: `content/style.css` is loaded
after the engine stylesheet, so a rule such as `.page-article-body p.img-only { text-align:
left; }` switches the default off site-wide.

#### Image gallery (`gallery` blocks)

Several images – screenshots, for instance – can be shown as a grid of thumbnails with
captions instead of one below the other. It is written as a fenced code block with the
language `gallery` (the same idea as `` ```plantuml `` and `` ```math ``):

````markdown
```gallery
width: 200
ratio: 16/9
login.png     | Logging in
overview.png  | The overview screen
detail.png
```
````

- **One image per line**; everything after the `|` becomes the caption. Leave the `|` out and
  the image gets no caption.
- **Emphasis:** `**…**` inside a caption becomes bold. Markdown does not format inside a
  fenced block, so the template evaluates this one marker itself – enough to lift a name out
  of a card that also carries a role, a work or a place. The `alt` text drops the asterisks.
- **Tiles without a photo:** a line that starts with `|` names no image and becomes a
  text tile – for an entry that has no picture (yet), such as a vacant post or an award
  winner without a photograph. An empty box in the tile format takes the image's place,
  so the grid and the captions stay aligned; its dashed outline marks the gap as
  deliberate rather than as an image that failed to load.
- **Multi-line captions:** a `;` inside the caption becomes a line break – the same notation
  the `map` block uses for its popups. That is what turns a gallery into a set of cards
  (`portrait.jpg | Name; Role; Place; e-mail`). The `alt` text stays on one line, with commas.
- File names go through the **same cascade** as every other image – an `images/` prefix is not
  needed, and a language-specific file silently replaces the shared one.
- **Size:** an optional `width: <pixels>` line sets the thumbnail width for that gallery
  (default 200), and `ratio: <w/h>` the tile’s aspect ratio (default `4/3`; `16:9` and `16/9`
  are both accepted, as is a plain number such as `1`). Values that are not well formed are
  ignored, so a typo falls back to the defaults instead of producing broken CSS. The defaults
  themselves live in `style.css` as `--gallery-width` and `--gallery-ratio`.
- All thumbnails of one gallery share that tile format, and the image is **fitted, never
  cropped** – so mixed portrait and landscape images still line up and the captions stay on one
  baseline. For a gallery of 16:9 screenshots, `ratio: 16/9` removes the empty bands above and
  below them.
- Clicking a thumbnail opens the **lightbox** that every content image uses. There is therefore
  no second, full-resolution copy of the file to maintain – but the thumbnail *is* the original
  scaled down by the browser, so very large images are worth shrinking before adding them.

### Fonts (self-hosted)

The body font **Rubik** is served from the site itself, not from Google. `assets/fonts/`
holds one variable `woff2` per subset (`latin`, `latin-ext` – enough for German, English,
Polish, Czech and Romanian), `assets/css/fonts.css` declares them with a `300 700` weight
range, and `header.ftl` links that stylesheet. Rubik is licensed under the SIL Open Font
License 1.1 (`assets/fonts/OFL.txt`), which explicitly permits self-hosting.

This is deliberate: a `<link>` to `fonts.googleapis.com` sends every visitor's IP address to
Google on every page view, which German courts have found to breach the GDPR (LG München I,
3 O 17493/20). A built site therefore loads **no third-party resources at all** – worth
keeping that way, and worth checking after adding embeds.

To change the font, fetch the Google Fonts CSS for it, keep one `@font-face` per subset
(Google repeats the same variable file for each weight), point `src` at `../fonts/<file>`
and update `--font-main` in `style.css`.

### Site-specific styles (`content/style.css`)

`assets/css/style.css` belongs to the engine and is shared by every site built with it. A site
that needs to deviate – a larger logo caption, its own accent colour – puts a `style.css` next
to its `meta.properties`:

```css
/* content/style.css */
.logo-sub { font-size: 0.95rem; }
```

It is published as `css/site.css` and linked **after** the engine’s stylesheet, so its rules
win without `!important`. Prefer redefining the colour variables from `:root` over restyling
single elements – they carry through to night mode and print automatically. The file is
optional; where a site does not bring one, an empty `css/site.css` is written so that the
templates can link it unconditionally.

### Automatic values (date, copyright)

- `date` may be omitted from the front matter and is then derived from the file's last
  modification time.
- The copyright year and "last modified on …" in the footer are determined from the build date.

### Enabling LaTeX/formulas (`math`)

Formula typesetting is only loaded on pages that request it – via `math=true` in the front
matter. It uses the **locally bundled** MathJax (`assets/js/tex-svg.js`, SVG output → no
external fonts, no CDN). The delimiters are `$…$` (inline) and `$$…$$` (displayed); in addition,
`` ```math `` code blocks are turned into displayed formulas. `$` delimiters are used on
purpose instead of `\(…\)`, because the latter would be destroyed by the Markdown parser.

### TikZ and pgfplots figures (`tikz` blocks)

A `` ```tikz `` code block is compiled at build time and replaced by an SVG, exactly like a
`` ```plantuml `` block. The block may hold the bare *inside* of a `tikzpicture` (a pgfplots
`axis` included), one or more complete `tikzpicture` environments, or a whole document
starting with `\documentclass` (used as is). Leading comment lines `% width=55%` and
`% alt=…` set the image width (any CSS width) and its alternative text. Standalone `*.tikz`
files next to the pages are rendered to `images/tikz/<same path>.svg` and embedded like
any image. The tutorial page "TikZ and pgfplots" shows all of it live.

**Toolchain.** There is no TeX in Java, so the build runs an installed `latex` (DVI output)
and `dvisvgm`; both must be on the `PATH`, or named via the environment variables
`TIKZ_LATEX` and `TIKZ_DVISVGM`. The DVI route is deliberate: pgf's native `dvisvgm`
driver turns fills, shadings and opacity into plain SVG without Ghostscript, and
`--no-fonts` converts every glyph to a path, so the site needs no fonts for the figures.
Required TeX packages: `tikz`/`pgf`, `pgfplots`, `preview` (crops the page to the figure),
`amsmath`, and the Type 1 fonts (`cm-super`). The Debian/Ubuntu package set is
`texlive-pictures preview-latex-style cm-super dvisvgm` (about 230 MB without recommends);
`texlive-latex-extra` on top if figures need e.g. the `standalone` class.

**CI.** GitHub's and GitLab's runners ship no TeX. The workflow templates
(`.github/workflows/pages.yml`, `content-repo.github-workflow.yml`,
`content-repo.gitlab-ci.yml`) install the package set above with `apt-get` in a step of
their own, right after the fonts for PlantUML – about a minute per run. A content repo
without `tikz` blocks can drop that step.

**Preamble.** Every block is prefixed with `tikz`, `pgfplots` (`compat=newest`),
`amsmath`/`amssymb`, `fontenc`/`inputenc`. Additional packages, TikZ libraries, pgfplots
settings and macros go into `tikz-preamble.tex` files that cascade like `meta.properties`:
`content/tikz-preamble.tex` (site), `content/<lecture>/tikz-preamble.tex` (lecture),
`content/<lecture>/<lang>/tikz-preamble.tex` (language) – every file on the path is appended,
in that order. A preamble that itself starts with `\documentclass` replaces the built-in
head.

**Missing or failing.** If `latex` or `dvisvgm` is not found, the build prints a warning and
writes a visible placeholder SVG for every figure that has not been rendered before (without
a hash marker, so the next build with TeX renders it); everything else is built as usual. A
block that LaTeX rejects **fails** the build – the message names the page and block
(`<page>-<n>.svg`), quotes the `!` lines of the log, and points at the scratch folder
`target/tikz-work/<page>-<n>/` with the full `figure.tex` and `figure.log`. The figures are
rendered on a white background in both themes (class `tikz-figure` in `assets/css/style.css`),
just like the PlantUML diagrams.

### Bibliographies (`bibliography`, `citationStyle`)

References are kept in BibTeX files and cited by key; the tutorial page **"References"**
shows it live. A page (or, via `meta.properties`, a whole lecture) names its file(s):

```properties
# several files: bibliography=a.bib, b.bib
bibliography=literatur.bib
# optional, default ieee
citationStyle=ieee
```

In the text, `[@key]` or `[@a; @b]` cites, and a line holding only `[BIB]` becomes the list of
the entries **cited on that page**, in the page's language (`de` → de-DE, otherwise en-US).
A line `[BIB file.bib]` lists **every entry of that file**, newest first (by `year` and
`month`, ties in file order) – for a publication list, which cites nothing; several such
lines make several sections. The file is looked up like the others and need not be named
in `bibliography=`; an author–year style such as `apa` suits such lists better than a
numeric one.
Numeric styles number the sources in order of first citation; every citation links to its
entry. Both are rendered at build time by `Bibliography` (citeproc-java), so the page contains
finished HTML – search, print and slides need nothing extra.

- **Lookup:** `.bib` files and a style ending in `.csl` are searched next to the page first,
  then in each parent folder up to `content/` – one shared file per lecture is enough.
- **Bundled styles** (`src/main/resources/csl/`, CC BY-SA 3.0 from the
  [CSL style repository](https://github.com/citation-style-language/styles)): `ieee`,
  `springer-vancouver-brackets`, `din-1505-2-numeric`, `din-1505-2`, `apa`. Any other style:
  put its `.csl` file into `content/` and set `citationStyle=<file>.csl`, or add it to the
  resources folder.
- **Code stays code:** inside fenced blocks and inline code spans, `[@key]` and `[BIB]` are
  not touched, so the syntax can be documented.
- **Errors never fail the build:** an unknown key stays visible (highlighted, class
  `citation-missing`); unknown keys, missing files and a missing `[BIB]` are reported as
  `[bib] WARNING` on the console.

### Maps (`map` blocks)

A map with pins is written as a fenced code block with the language `map` – the lines with a
colon configure it, every other line is one pin:

````markdown
```map
height: 340
49.1469, 9.2166 | Bildungscampus | Bildungscampus 13; 74076 Heilbronn | https://www.hs-heilbronn.de
49.1225, 9.2108 | Campus Sontheim | Max-Planck-Straße 39; 74081 Heilbronn
```
````

A pin line is `latitude, longitude | title | line; line; … | link`; only the two coordinates
(decimal degrees) are required. Without `center`/`zoom` the map picks the section so that all
pins fit.

| Line | Meaning |
|------|---------|
| `height: 340` | height in pixels (default 380) |
| `center: 49.1, 9.2` | fixed centre instead of the automatic section |
| `zoom: 12` | zoom level (0 = world, 19 = house number) |
| `data: name` | pins from `content/data/name.json` |
| `tiles: …` | a different tile server (default: OpenStreetMap) |
| `attribution: …` | credit for the map material |
| `filter: field \| Label \| English label` | drop-down over one field of the entries |
| `search: placeholder \| English placeholder` | text box searching the whole text of an entry |
| `list: true` | list of matches below the map, headed "Results:" |

The three last lines build a **filter bar**: the drop-down is filled from the
values actually present in the data (no second list to maintain in the Markdown),
the text box matches title, subtitle and every line – postcode and town
included – and the list below the map jumps to a pin when clicked. A query
consisting of digits only is taken as a postcode: it matches entries whose
"postcode town" line *starts* with those digits (`90` finds 90429 Nürnberg but
not a phone number or house number containing 90); any other query matches
anywhere in the text. A counter
shows how many of the entries are visible, and everything filters in the browser,
with the map re-fitting to what is left.

The bar follows the **interface language**: the English label goes after the second
bar in the block, an entry may carry `<field>_en` next to `<field>` to translate the
drop-down’s values, and "All", "Reset" and "Results:" come from `map.all`,
`map.reset`, `map.results` in the language files. Filtering always runs on the base
field, so switching language relabels the bar without disturbing the selection.

**Longer lists** – an address register, say – belong in `content/data/<name>.json` rather than in
the prose. Required per entry are `lat` and `lon`; `title`, `subtitle`, `lines[]`, `href` and
`hrefText` are optional:

```json
[
  { "lat": 49.1469, "lon": 9.2166, "title": "Bildungscampus",
    "subtitle": "Hochschule Heilbronn",
    "lines": ["Bildungscampus 13", "74076 Heilbronn"],
    "href": "https://www.hs-heilbronn.de", "hrefText": "hs-heilbronn.de" }
]
```

`DataBundle` turns each such file into `data/<name>.js` (`window.MAPDATA["<name>"] = …`), which
the page includes as a script. Nothing is fetched at runtime, so a map also works when the site
is opened through `file://` – the same reasoning as for the search index. Pins written in the
block and pins from `data:` add up.

Three things are worth knowing:

- **One tile server for the whole site:** `mapTiles` and `mapAttribution` in
  `content/meta.properties` set the default for every map, so the address does
  not have to be repeated per block; `tiles:`/`attribution:` in a block still win
  over it.
- The **map material** is loaded from a tile server *while reading* (OpenStreetMap by default).
  Unlike formulas and diagrams, a map is therefore **not** self-contained: without a network it
  stays empty, and the tile server learns the reader’s IP address – worth a line in a privacy
  statement. `tiles:` points the map at a different (or self-hosted) server.
- **Leaflet** is bundled locally (`assets/js/leaflet.js`, `assets/css/leaflet.css`, marker images
  in `assets/css/images/`) and is loaded only on pages that actually contain a map.
- The **mouse wheel** zooms only with Ctrl/Cmd held down; otherwise scrolling through the page
  would get caught in the map.

The lecture "Tutorial: Authoring a Lecture" has a page *Karten/Maps* with both variants live.

### Interactive demos (`demo` blocks)

A simulation or visualization that runs as JavaScript on the page is written as a fenced code
block with the language `demo`:

````markdown
```demo
src: sortieren.js
title: Bubble sort step by step
values: 5 2 8 1 6
```
````

| Line | Meaning |
|------|---------|
| `src: name.js` | the demo's script, from a `demos` folder |
| `name: xyz` | name the script registers under (default: file name without `.js`) |
| `title: …` | heading above the demo |
| `height: 420` | minimum height of the area in pixels |
| anything else | passed to the script as `ctx.options` |

Scripts live in `demos/` folders, resolved through the same cascade as the images
(`content/demos/`, `content/<lecture>/common/demos/`, `content/<lecture>/<lang>/demos/`) and
published to `<lecture>/<lang>/demos/` next to the page. A script registers itself:

```javascript
SiteDemo.register('sortieren', function (root, ctx) {
    // root: the empty area of the block; ctx: options and helpers
});
```

`ctx` brings the block's settings (`options`, `num`), the language (`lang`, `t(de, en)`,
`onLang`), small builders (`el`, `svg`, `button`, `fmt`) and `stepper` – a step debugger for
pseudocode: a listing with the current line highlighted and buttons for step into, step over,
play and reset. Its program is a generator function that yields `{line, depth, mark}` before
every line. The header comment of `assets/js/demo.js` is the reference; the tutorial page
"Interactive Demos" shows it live. Without `src`, the rest of the block is taken as the body of
`function (root, ctx) {…}` – for demos of a few lines.

`demo.js` is loaded only on pages with a demo, and each script only once per page. The button
labels can be overridden through the UI strings `demo.step`, `demo.over`, `demo.play`,
`demo.pause`, `demo.reset` and `demo.speed`.

### Exam relevance of sections

A lecture can state which sections, chapters or whole pages are **relevant for the exam**. The
selection is made with check boxes in the browser, not in the Markdown, and it survives
reordering and renaming of slides.

**Three states.** By default a page – an entry of the sidebar – makes *no statement*: readers see
nothing. As soon as a selection has been started on a page, it is a page *with information*:
everything on it is relevant unless it has been unticked as *not relevant*. A new slide on such a
page is therefore relevant by default.

**Editing.** Build the site, then start the local editing mode:

```bash
mvn package
mvn exec:exec@exam-edit            # http://localhost:8088/, other port: -Dexam.port=…
```

`ExamEditServer` serves the built site on the loopback address and adds a check box to every
heading of level 1 to 3 and to every entry of a page's table of contents. Unticking saves at
once and makes the page a page with information. A chapter covers all its sections, the first
heading of a page the whole page. A bar below the page title also marks a page as fully
relevant, resets a page to "no statement" and – after a confirmation with a slide switch – resets
the whole lecture (one version or all). The n-th heading of a page is matched to the n-th heading
of its Markdown file, so rebuild after changing the structure of a page.

**What is stored.** A heading gets a fixed id when it is first needed – a comment line directly
below it, written into all language versions of the page (if they have the same sequence of
headings):

```markdown
### Software
<!-- sid: lxovli -->
```

The lecture's folder gets `exam.properties`: `+<sid>=…` names a page with information (the id of
its first heading), `<sid>=…` a section that is not relevant; page and title behind the ids are
only there for reading. The selection becomes visible to readers once these files are checked in
and `examShow=true` is set.

| `meta.properties` of the lecture | Meaning |
|------|---------|
| `examVariants=Bachelor, Master` | several versions: one file each (`exam-bachelor.properties`, …), offered as a choice in the bar and in editing mode. Without it there is one version. |
| `examVariantLabels=BA, MA` | optional short names for that choice in the header, in the same order (the full name stays as tooltip and in the file names). |
| `examNoInfo=false` | all pages of the lecture count as pages with information. Default `true`: only pages with a started selection do. |
| `examShow=true` | show the selection to readers – for the lecture, or site-wide in `content/meta.properties` (the lecture's value wins). Default `false`: nothing appears, however much has been selected. Editing does not depend on it. |

**What readers see.** `ExamRelevance` publishes the selection of every lecture as
`[<lecture>/]exam-data.js` (`null` if the lecture has none or does not show it; `js/exam.js` is
then not even fetched). On pages with information every heading gets a sign to its right – a
green tick for relevant, a red cross for not relevant – and the heading of a section that is not
relevant is coloured in a muted tone, as is its entry in the table of contents. In the sidebar a
page with information carries the green tick as soon as a single section of it is relevant; a
page on which nothing is relevant is muted. The content itself is left as it is.

For the lecture as a whole, the header gets a switch next to the language switch that shows or
hides this marking – the content is always shown in full, whatever the switch says – and, if
there are several versions, the choice of the version. Both travel through all internal links as
the URL parameters `exam` (`on` | `off`) and `examv`, like the view (`view`). The labels can be
overridden through the UI strings `exam.on`, `exam.off`, `exam.toggle`, `exam.toggleShort` and
`exam.variant`.

A content repository with its own `pom.xml` needs an `exam-edit` execution of the exec plugin
that runs `de.hshn.lectures.build.ExamEditServer <content> <site> <port>` with the engine's
classes.

### Smooth scrolling

Links to a target on the same page (the `[TOC]`, heading anchors) scroll there smoothly rather
than jumping; the page scrolls in `.page-scroll` between header and footer, so a target is never hidden behind the header. Readers who
have asked their system for reduced motion (`prefers-reduced-motion`) get the instant jump.

### Syntax highlighting

Code blocks with a language tag (`` ```java ``, `` ```sql ``, `` ```python ``, etc.) are
highlighted in colour. This uses [highlight.js](https://highlightjs.org/), **bundled locally**
(`assets/js/highlight.min.js`, common languages incl. Java/SQL/Python; no CDN), with the colour
scheme in `assets/css/highlight.css`. Only blocks **with** a language tag are colourized on the
client; blocks without a language stay untouched (handy for verbatim examples). No configuration
is needed – the language tag in the Markdown is enough.

## License

This project is licensed under the **Apache License, Version 2.0**. The full license text is
in the [`LICENSE`](LICENSE) file.

```
Copyright 2026 Daniel Pfeifer, Heilbronn University

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
```

The bundled MathJax (`assets/js/tex-svg.js`), highlight.js and lunr.js are themselves licensed
under the Apache-2.0 / BSD / MIT licenses of their respective projects.
