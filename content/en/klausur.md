title=Exam Relevance
navorder=12
~~~~~~

# Exam Relevance
<!-- sid: tut001 -->

[TOC]

_Marking sections, chapters or whole pages as "not relevant for the exam" – with ticks in the browser, robust against reordering and renaming._

## Three states
<!-- sid: tut002 -->

Every page of a lecture – i.e. every entry of the sidebar – is in one of two basic states:

- **No information** (the default): the page says nothing about exam relevance. Readers see neither a bar nor any marking there.
- **With information:** as soon as you untick the first box on the page, the rule there is: everything is **relevant for the exam** except what has been unticked as **not relevant**.

This page has information, and the display is switched on in the tutorial. That is why you see here:

- **A sign at every heading:** a green tick for "relevant for the exam", a red cross for "not relevant for the exam". The heading of a section that is not relevant is also coloured in a muted tone – like "[A section to try it out](#a-section-to-try-it-out)" further down –, and so is its entry in the table of contents. The same signs follow the entries there. The content itself stays unchanged.
- **In the sidebar on the left:** a page with information carries the green tick as soon as a single section of it is relevant. If nothing on the page is relevant, its entry is coloured in a muted tone. Pages without information stay unchanged.
- **In the header next to the language switch** the switch "Exam": it shows or hides this marking for the whole lecture. The content itself always stays fully visible. The setting travels along as you click on (parameter `exam` in the address).
- If there are several versions, the choice of the version is next to it.

On a page with information a new slide is relevant by itself.

## Unticking in editing mode
<!-- sid: tut003 -->

You make the selection in the browser, not in the Markdown:

    mvn package
    mvn exec:exec@exam-edit

The second command starts a small server on your own machine (<http://localhost:8088/>, another port with `-Dexam.port=…`). It shows the built site, every heading and every entry of the table of contents has a check box, and a bar below the page title shows the state of the page:

- **Unticking** means "not relevant for the exam". The change is saved at once, and the page thereby becomes a page with information.
- A **chapter** covers all its sections, the **page heading** the whole page. If you tick a section inside an unticked chapter again, the rest stays unticked.
- If everything on a page is relevant, mark it with the button **"Mark the page as fully relevant for the exam"** – unticking alone could not express that.
- **"Reset page"** takes a page back to "no information". **"Reset lecture …"** deletes the selection of the whole lecture after a confirmation with a slide switch (with several versions optionally only the chosen one).
- In the sidebar a dot shows which pages already have information.
- After changing the structure of a page, rebuild the site; otherwise page and Markdown no longer match (the server says so).

## What gets stored
<!-- sid: tut004 -->

**In the Markdown**, a heading gets a fixed id when it is first unticked – a comment line directly below it, the same in all language versions of the page:

    ### Software
    <!-- sid: lxovli -->

The id stays with the heading when you reorder or rename slides. It only has to move along if you move a slide into another file.

**In the lecture's folder**, `exam.properties` is created. A line with `+` names a page with information (by the id of its first heading), the other lines the sections that are not relevant. Page and title behind them are only there for reading:

    +k2m8qa=svm | Support Vector Machines (SVMs)
    lxovli=svm | Software

Both files belong in the repository. The selection becomes visible once it is checked in and the display is switched on (see "[Switching the display on](#switching-the-display-on)").

## Several versions
<!-- sid: tut005 -->

If a lecture needs several versions – for bachelor's and master's students, say – name them in its `meta.properties`:

    examVariants=Bachelor, Master
    examVariantLabels=BA, MA

Then there is one file per version (`exam-bachelor.properties`, `exam-master.properties`), and the choice of the version appears in the header – for readers as well as in editing mode. The second line is optional: it gives short names for the choice in the header so that it needs little room; the full name appears as a tooltip. Without `examVariants` there is a single version.

## Reversing the default
<!-- sid: tut006 -->

If a lecture is to count as "with information" on **all** pages – i.e. "relevant for the exam" wherever nothing is unticked – its `meta.properties` says:

    examNoInfo=false

The default is `examNoInfo=true`: pages without a started selection say nothing.

## Switching the display on
<!-- sid: tut008 -->

Readers see the selection only once the display is switched on:

    examShow=true

In a lecture's `meta.properties` this applies to that lecture, in `content/meta.properties` to the whole site (the lecture's value takes precedence). The default is `examShow=false`: you can untick and check in at leisure without any of it appearing. The editing mode works independently of this and says so in its bar as long as the display is off; the switch "Exam", too, only exists once the display is on.

## A section to try it out
<!-- sid: tut007 -->

This section is listed in the tutorial's `exam.properties` and is therefore marked as not relevant for the exam. Switch off "Exam" in the header, and the marking disappears – the section stays.
