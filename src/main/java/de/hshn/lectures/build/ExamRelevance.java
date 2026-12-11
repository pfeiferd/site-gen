package de.hshn.lectures.build;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;

/**
 * Exam relevance of the sections of a lecture.
 *
 * <p>Every heading of level 1 to 3 can carry a stable <em>section id</em>: a
 * comment line directly below it, {@code <!-- sid: k7f3q2 -->}. The id stays
 * with the heading when slides are reordered or renamed, and it is the same in
 * all language versions of a page. A lecture lists the sections that are
 * <em>not</em> relevant for the exam in a file in its folder:</p>
 *
 * <pre>
 * content/&lt;lecture&gt;/exam.properties             one version for the lecture
 * content/&lt;lecture&gt;/exam-&lt;variant&gt;.properties   one file per variant, if
 *                                               meta.properties sets e.g.
 *                                               examVariants=Bachelor, Master
 * </pre>
 *
 * <p>Each line is {@code <sid>=<page> | <title>}; only the id counts, the rest
 * is written for the reader. Listing a chapter covers all its sections,
 * listing the first heading of a page covers the whole page.</p>
 *
 * <p>There are three states. By default a page makes <em>no statement</em>
 * about exam relevance and nothing is shown to readers. A page for which a
 * selection has been started is listed with a line {@code +<sid>=…} (the id of
 * its first heading); on such a page every section is relevant unless it is
 * listed as not relevant, so a new slide there is relevant without further ado.
 * {@code examNoInfo=false} in the lecture's {@code meta.properties} turns the
 * default around: then every page of the lecture counts as a page with
 * information. Readers see the selection only with {@code examShow=true},
 * set for a lecture or for the whole site.</p>
 *
 * <p>{@link #run()} publishes these files for the browser as
 * {@code <output>/<lecture>/exam-data.js} (a script instead of JSON for the same
 * reason as in {@link DataBundle}); {@code assets/js/exam.js} marks the sections
 * and offers the filter. The files themselves are written by
 * {@link ExamEditServer}, the local editing mode.</p>
 */
public final class ExamRelevance {

    /** {@code meta.properties} key: comma-separated names of the variants. */
    static final String KEY_VARIANTS = "examVariants";
    /** Optional short names of the variants for the choice in the header, in the same order. */
    static final String KEY_VARIANT_LABELS = "examVariantLabels";
    /**
     * {@code meta.properties} key, default {@code true}: pages without a started
     * selection make no statement. {@code false}: all pages of the lecture do.
     */
    static final String KEY_NO_INFO = "examNoInfo";
    /**
     * {@code meta.properties} key, default {@code false}: show the selection to
     * readers. {@code true} switches the display on – for one lecture in its
     * {@code meta.properties}, for the site in {@code content/meta.properties}
     * (the lecture's own value wins). The selection itself and the editing
     * mode do not depend on it.
     */
    static final String KEY_SHOW = "examShow";
    /** Prefix of the lines that name the pages with information. */
    private static final String INFO_PREFIX = "+";

    /** Content of an exam file: sections that are not relevant, pages with information. */
    record Selection(Set<String> excluded, Set<String> info) {
        boolean isEmpty() {
            return excluded.isEmpty() && info.isEmpty();
        }
    }

    private static final List<String> LANGS = List.of("de", "en");
    private static final Pattern FENCE = Pattern.compile("^ {0,3}(`{3,}|~{3,})(.*)$");
    private static final Pattern HEADING = Pattern.compile("^ {0,3}(#{1,3})[ \\t]+(.*?)(?:[ \\t]+#+)?[ \\t]*$");
    private static final Pattern SID = Pattern.compile("^\\s*<!--\\s*sid:\\s*([a-z0-9]+)\\s*-->\\s*$");
    private static final String ALPHABET = "abcdefghijklmnopqrstuvwxyz0123456789";
    private static final SecureRandom RANDOM = new SecureRandom();

    /** A heading of level 1 to 3 in a Markdown file. */
    record Heading(int line, int level, String sid, String title) {
    }

    private final Path contentDir;
    private final Path outputDir;

    public ExamRelevance(Path contentDir, Path outputDir) {
        this.contentDir = contentDir.toAbsolutePath().normalize();
        this.outputDir = outputDir.toAbsolutePath().normalize();
    }

    /** Writes {@code exam-data.js} for every lecture that uses exam relevance. */
    public void run() throws IOException {
        if (!Files.isDirectory(contentDir)) {
            return;
        }
        int written = 0;
        written += publish(contentDir, outputDir) ? 1 : 0;   // flache Struktur
        try (Stream<Path> children = Files.list(contentDir)) {
            for (Path dir : children.filter(Files::isDirectory).sorted().toList()) {
                String slug = dir.getFileName().toString();
                if (LANGS.contains(slug) || ImageCascade.isStaticApp(dir)) {
                    continue;
                }
                if (Deploy.isWithheldFolder(contentDir, dir)) {
                    continue;   // interne Vorlesung: in der Auslieferung auch keine exam-data.js
                }
                written += publish(dir, outputDir.resolve(slug)) ? 1 : 0;
            }
        }
        if (written > 0) {
            System.out.println("[exam] exam relevance published for " + written + " lecture(s) → <output>/[<lecture>/]exam-data.js");
        }
    }

    /**
     * Every lecture gets the file, so that the pages can load it without asking
     * whether it exists: the data if the lecture uses exam relevance, otherwise
     * {@code null} – then {@code exam.js} is not even fetched.
     */
    private boolean publish(Path lectureDir, Path outDir) throws IOException {
        if (!hasLanguageFolder(lectureDir)) {
            return false;
        }
        boolean used = uses(lectureDir) && shown(contentDir, lectureDir);
        Files.createDirectories(outDir);
        Files.writeString(outDir.resolve("exam-data.js"),
                "window.EXAM_DATA = " + (used ? dataJson(lectureDir, true) : "null") + ";\n", StandardCharsets.UTF_8);
        return used;
    }

    /** Does the lecture in {@code lectureDir} use exam relevance at all? */
    static boolean uses(Path lectureDir) throws IOException {
        Map<String, String> meta = MetaMerge.loadMap(lectureDir.resolve("meta.properties"));
        if (meta.containsKey(KEY_VARIANTS) || meta.containsKey(KEY_NO_INFO)) {
            return true;
        }
        for (String v : variants(lectureDir)) {
            if (Files.isRegularFile(examFile(lectureDir, v))) {
                return true;
            }
        }
        return false;
    }

    /** Is the selection shown to readers ({@link #KEY_SHOW}; lecture before site, default no)? */
    static boolean shown(Path contentDir, Path lectureDir) throws IOException {
        String own = MetaMerge.loadMap(lectureDir.resolve("meta.properties")).get(KEY_SHOW);
        String site = MetaMerge.loadMap(contentDir.resolve("meta.properties")).get(KEY_SHOW);
        String value = own != null ? own : site;
        return value != null && value.trim().equalsIgnoreCase("true");
    }

    /** Do pages without a started selection make no statement (the default)? */
    static boolean noInfo(Path lectureDir) throws IOException {
        return !MetaMerge.isFalse(MetaMerge.loadMap(lectureDir.resolve("meta.properties")).get(KEY_NO_INFO));
    }

    private static boolean hasLanguageFolder(Path lectureDir) {
        return LANGS.stream().anyMatch(l -> Files.isDirectory(lectureDir.resolve(l)));
    }

    /** Names of the variants; a single empty name if the lecture has only one version. */
    static List<String> variants(Path lectureDir) throws IOException {
        String raw = MetaMerge.loadMap(lectureDir.resolve("meta.properties")).get(KEY_VARIANTS);
        List<String> names = new ArrayList<>();
        if (raw != null) {
            for (String part : raw.split(",")) {
                if (!part.isBlank()) {
                    names.add(part.trim());
                }
            }
        }
        return names.isEmpty() ? List.of("") : names;
    }

    /** The file listing the sections that are not relevant in {@code variant}. */
    static Path examFile(Path lectureDir, String variant) {
        String slug = variant.toLowerCase().replaceAll("[^a-z0-9]+", "-").replaceAll("^-|-$", "");
        return lectureDir.resolve(slug.isEmpty() ? "exam.properties" : "exam-" + slug + ".properties");
    }

    /** Reads an exam file (an empty selection if the file is absent). */
    static Selection load(Path file) throws IOException {
        Selection sel = new Selection(new LinkedHashSet<>(), new LinkedHashSet<>());
        for (String key : MetaMerge.loadMap(file).keySet()) {
            if (key.startsWith(INFO_PREFIX)) {
                sel.info().add(key.substring(INFO_PREFIX.length()));
            } else {
                sel.excluded().add(key);
            }
        }
        return sel;
    }

    /**
     * Writes an exam file in the order of {@code index} (page by page, top to
     * bottom) so that the file changes as little as possible between saves. An
     * empty selection removes the file.
     *
     * @param index all known ids of the lecture with "page | title".
     */
    static void save(Path file, Selection sel, Map<String, String> index) throws IOException {
        if (sel.isEmpty()) {
            Files.deleteIfExists(file);
            return;
        }
        StringBuilder sb = new StringBuilder();
        sb.append("# Exam relevance, written by the editing mode (ExamEditServer). Only the ids count.\n");
        sb.append("# +<sid>=<page> | <title>   a page with information: its sections are relevant unless listed below\n");
        sb.append("#  <sid>=<page> | <title>   a section (chapter, whole page) that is NOT relevant for the exam\n");
        for (Map.Entry<String, String> e : index.entrySet()) {
            if (sel.info().contains(e.getKey())) {
                sb.append(INFO_PREFIX).append(e.getKey()).append('=').append(e.getValue()).append('\n');
            }
        }
        for (Map.Entry<String, String> e : index.entrySet()) {
            if (sel.excluded().contains(e.getKey())) {
                sb.append(e.getKey()).append('=').append(e.getValue()).append('\n');
            }
        }
        for (String sid : sel.info()) {      // Kennungen, die es im Markdown nicht mehr gibt
            if (!index.containsKey(sid)) {
                sb.append(INFO_PREFIX).append(sid).append("=? | (page not found)\n");
            }
        }
        for (String sid : sel.excluded()) {
            if (!index.containsKey(sid)) {
                sb.append(sid).append("=? | (section not found)\n");
            }
        }
        Files.writeString(file, sb.toString(), StandardCharsets.UTF_8);
    }

    /**
     * Removes the selection of a lecture – of one variant, or of all if
     * {@code variant} is {@code null}. The ids in the Markdown stay.
     */
    static void reset(Path lectureDir, String variant) throws IOException {
        for (String v : variants(lectureDir)) {
            if (variant == null || variant.equals(v)) {
                Files.deleteIfExists(examFile(lectureDir, v));
            }
        }
    }

    /* ------------------------------------------------------------------
       Ueberschriften und Kennungen im Markdown
       ------------------------------------------------------------------ */

    /**
     * The headings of level 1 to 3 of a Markdown text in document order, as the
     * Markdown parser sees them: nothing inside fenced code blocks, HTML
     * comments (which is where the front matter may live) or JBake's front
     * matter counts.
     */
    static List<Heading> headings(String markdown) {
        String[] lines = markdown.split("\\r?\\n", -1);
        List<Heading> result = new ArrayList<>();
        char fenceChar = 0;
        int fenceLen = 0;
        boolean inComment = false;
        for (int i = frontMatterEnd(lines); i < lines.length; i++) {
            String line = lines[i];
            if (inComment) {
                inComment = !line.contains("-->");
                continue;
            }
            Matcher f = FENCE.matcher(line);
            if (fenceChar != 0) {
                if (f.matches() && f.group(1).charAt(0) == fenceChar
                        && f.group(1).length() >= fenceLen && f.group(2).isBlank()) {
                    fenceChar = 0;
                }
                continue;
            }
            if (f.matches() && !(f.group(1).charAt(0) == '`' && f.group(2).indexOf('`') >= 0)) {
                fenceChar = f.group(1).charAt(0);
                fenceLen = f.group(1).length();
                continue;
            }
            if (line.stripLeading().startsWith("<!--") && !line.contains("-->")) {
                inComment = true;
                continue;
            }
            Matcher h = HEADING.matcher(line);
            if (h.matches()) {
                String sid = null;
                if (i + 1 < lines.length) {
                    Matcher s = SID.matcher(lines[i + 1]);
                    if (s.matches()) {
                        sid = s.group(1);
                    }
                }
                result.add(new Heading(i, h.group(1).length(), sid, h.group(2).strip()));
            }
        }
        return result;
    }

    private static int frontMatterEnd(String[] lines) {
        for (int i = 0; i < lines.length; i++) {
            String line = lines[i];
            if (line.matches("~{6,}\\s*")) {
                return i + 1;
            }
            if (!line.isBlank() && line.indexOf('=') < 0) {
                return 0;
            }
        }
        return 0;
    }

    /**
     * Gives the headings at the positions {@code ordinals} (0-based, counted
     * over the headings of level 1 to 3) an id where they have none, in
     * {@code file} and in the same page of the other languages – there only if
     * the page has the same sequence of heading levels, so that the position
     * means the same heading.
     *
     * @return notes for the editor, e.g. about a language version that differs.
     */
    static List<String> ensureIds(Path lectureDir, Path file, List<Integer> ordinals) throws IOException {
        List<String> notes = new ArrayList<>();
        if (ordinals.isEmpty()) {
            return notes;
        }
        List<Path> files = new ArrayList<>(List.of(file));
        String page = file.getFileName().toString();
        String ownLang = file.getParent().getFileName().toString();
        for (String lang : LANGS) {
            Path other = lectureDir.resolve(lang).resolve(page);
            if (!lang.equals(ownLang) && Files.isRegularFile(other)) {
                files.add(other);
            }
        }
        List<String[]> texts = new ArrayList<>();
        List<List<Heading>> all = new ArrayList<>();
        for (Path f : files) {
            String text = TextIO.read(f);
            texts.add(text.split("\n", -1));
            all.add(headings(text));
        }
        List<Heading> own = all.get(0);
        Set<String> taken = new LinkedHashSet<>(allIds(lectureDir).keySet());
        boolean[] changed = new boolean[files.size()];
        // Je Sprachfassung: Zeile -> einzufuegende Kennung.
        List<Map<Integer, String>> inserts = new ArrayList<>();
        boolean[] same = new boolean[files.size()];
        for (int k = 0; k < files.size(); k++) {
            inserts.add(new LinkedHashMap<>());
            same[k] = sameStructure(own, all.get(k));
            if (!same[k]) {
                notes.add(contentRelative(lectureDir, files.get(k)) + ": other sequence of headings than "
                        + contentRelative(lectureDir, file) + " - no ids set there.");
            }
        }
        for (int ord : ordinals) {
            if (ord < 0 || ord >= own.size()) {
                throw new IOException("No heading number " + ord + " in " + file + " - rebuild the site.");
            }
            // Vorhandene Kennung irgendeiner Sprachfassung uebernehmen, sonst neu.
            String sid = null;
            for (int k = 0; k < files.size() && sid == null; k++) {
                if (same[k]) {
                    sid = all.get(k).get(ord).sid();
                }
            }
            if (sid == null) {
                sid = newId(taken);
            }
            taken.add(sid);
            for (int k = 0; k < files.size(); k++) {
                if (!same[k]) {
                    continue;
                }
                Heading h = all.get(k).get(ord);
                if (h.sid() == null) {
                    inserts.get(k).put(h.line(), sid);
                    changed[k] = true;
                } else if (!h.sid().equals(sid)) {
                    notes.add(contentRelative(lectureDir, files.get(k)) + ": heading \"" + h.title()
                            + "\" already has the id " + h.sid() + " (expected " + sid + ").");
                }
            }
        }
        for (int k = 0; k < files.size(); k++) {
            if (!changed[k]) {
                continue;
            }
            String[] lines = texts.get(k);
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < lines.length; i++) {
                sb.append(lines[i]);
                if (i < lines.length - 1) {
                    sb.append('\n');
                }
                String sid = inserts.get(k).get(i);
                if (sid != null) {
                    // Zeilenende der Ueberschrift uebernehmen (\r\n bleibt \r\n).
                    String eol = lines[i].endsWith("\r") ? "\r\n" : "\n";
                    if (i == lines.length - 1) {
                        sb.append('\n');   // Ueberschrift war die letzte Zeile ohne Zeilenende
                    }
                    sb.append("<!-- sid: ").append(sid).append(" -->").append(eol);
                }
            }
            Files.writeString(files.get(k), sb.toString(), StandardCharsets.UTF_8);
        }
        return notes;
    }

    private static boolean sameStructure(List<Heading> a, List<Heading> b) {
        if (a.size() != b.size()) {
            return false;
        }
        for (int i = 0; i < a.size(); i++) {
            if (a.get(i).level() != b.get(i).level()) {
                return false;
            }
        }
        return true;
    }

    private static String newId(Set<String> taken) {
        while (true) {
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < 6; i++) {
                sb.append(ALPHABET.charAt(RANDOM.nextInt(ALPHABET.length())));
            }
            if (!taken.contains(sb.toString())) {
                return sb.toString();
            }
        }
    }

    private static String contentRelative(Path lectureDir, Path file) {
        return lectureDir.relativize(file).toString().replace('\\', '/');
    }

    /** The Markdown files of a lecture: first all of the first language, then the next. */
    private static List<Path> pages(Path lectureDir) throws IOException {
        List<Path> result = new ArrayList<>();
        for (String lang : LANGS) {
            Path dir = lectureDir.resolve(lang);
            if (Files.isDirectory(dir)) {
                try (Stream<Path> files = Files.list(dir)) {
                    result.addAll(files.filter(f -> f.getFileName().toString().endsWith(".md")).sorted().toList());
                }
            }
        }
        return result;
    }

    /** All ids of a lecture with "page | title" (the first language that has the id wins). */
    static Map<String, String> allIds(Path lectureDir) throws IOException {
        Map<String, String> index = new LinkedHashMap<>();
        for (Path file : pages(lectureDir)) {
            String page = pageSlug(file);
            for (Heading h : headings(TextIO.read(file))) {
                if (h.sid() != null) {
                    index.putIfAbsent(h.sid(), page + " | " + h.title());
                }
            }
        }
        return index;
    }

    /** Page name → id of its first heading, for marking whole pages in the sidebar. */
    static Map<String, String> pageIds(Path lectureDir) throws IOException {
        Map<String, String> result = new LinkedHashMap<>();
        for (Path file : pages(lectureDir)) {
            List<Heading> hs = headings(TextIO.read(file));
            if (!hs.isEmpty() && hs.get(0).sid() != null) {
                result.putIfAbsent(pageSlug(file), hs.get(0).sid());
            }
        }
        return result;
    }

    private static String pageSlug(Path file) {
        String name = file.getFileName().toString();
        return name.substring(0, name.length() - ".md".length());
    }

    /* ------------------------------------------------------------------
       JSON fuer den Browser
       ------------------------------------------------------------------ */

    /**
     * {@code {"variants":[…],"labels":[short names of the variants],"noInfo":true,"show":true,"excluded":{"<variant>":[ids]},
     * "info":{"<variant>":[ids of pages with information]},"pages":{"<page>":"<id>"},
     * "outline":{"<page>":[[level,"<id>"|null],…]}}}.
     */
    static String dataJson(Path lectureDir, boolean shown) throws IOException {
        List<String> variants = variants(lectureDir);
        List<Selection> sels = new ArrayList<>();
        for (String v : variants) {
            sels.add(load(examFile(lectureDir, v)));
        }
        StringBuilder sb = new StringBuilder("{\"variants\":[");
        for (int i = 0; i < variants.size(); i++) {
            sb.append(i > 0 ? "," : "").append(quote(variants.get(i)));
        }
        // Kurznamen der Fassungen fuer die Auswahl in der Kopfzeile (sonst der Name selbst).
        String rawLabels = MetaMerge.loadMap(lectureDir.resolve("meta.properties")).get(KEY_VARIANT_LABELS);
        String[] labels = rawLabels == null ? new String[0] : rawLabels.split(",");
        sb.append("],\"labels\":[");
        for (int i = 0; i < variants.size(); i++) {
            String label = i < labels.length && !labels[i].isBlank() ? labels[i].trim() : variants.get(i);
            sb.append(i > 0 ? "," : "").append(quote(label));
        }
        sb.append("],\"noInfo\":").append(noInfo(lectureDir)).append(",\"show\":").append(shown);
        sb.append(",\"excluded\":{");
        for (int i = 0; i < variants.size(); i++) {
            sb.append(i > 0 ? "," : "").append(quote(variants.get(i))).append(':').append(array(sels.get(i).excluded()));
        }
        sb.append("},\"info\":{");
        for (int i = 0; i < variants.size(); i++) {
            sb.append(i > 0 ? "," : "").append(quote(variants.get(i))).append(':').append(array(sels.get(i).info()));
        }
        sb.append("},\"pages\":{");
        int n = 0;
        for (Map.Entry<String, String> e : pageIds(lectureDir).entrySet()) {
            sb.append(n++ > 0 ? "," : "").append(quote(e.getKey())).append(':').append(quote(e.getValue()));
        }
        // Ueberschriften jeder Seite als [Ebene, Kennung]: damit weiss das Seitenmenue auch fuer
        // andere Seiten, ob dort noch irgendein Abschnitt klausurrelevant ist.
        sb.append("},\"outline\":{");
        n = 0;
        for (Map.Entry<String, List<Heading>> e : pageOutlines(lectureDir).entrySet()) {
            sb.append(n++ > 0 ? "," : "").append(quote(e.getKey())).append(":[");
            int k = 0;
            for (Heading h : e.getValue()) {
                sb.append(k++ > 0 ? "," : "").append('[').append(h.level()).append(',')
                        .append(h.sid() == null ? "null" : quote(h.sid())).append(']');
            }
            sb.append(']');
        }
        return sb.append("}}").toString();
    }

    /** Page name → its headings (the first language that has the page wins), for the sidebar. */
    static Map<String, List<Heading>> pageOutlines(Path lectureDir) throws IOException {
        Map<String, List<Heading>> result = new LinkedHashMap<>();
        for (Path file : pages(lectureDir)) {
            String page = pageSlug(file);
            List<Heading> hs = headings(TextIO.read(file));
            // Nur Seiten mit Kennung an der ersten Ueberschrift koennen Angaben haben.
            if (!result.containsKey(page) && !hs.isEmpty() && hs.get(0).sid() != null) {
                result.put(page, hs);
            }
        }
        return result;
    }

    private static String array(Set<String> items) {
        StringBuilder sb = new StringBuilder("[");
        int n = 0;
        for (String item : items) {
            sb.append(n++ > 0 ? "," : "").append(quote(item));
        }
        return sb.append(']').toString();
    }

    static String quote(String s) {
        StringBuilder sb = new StringBuilder("\"");
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '"':  sb.append("\\\""); break;
                case '\\': sb.append("\\\\"); break;
                case '\n': sb.append("\\n"); break;
                case '\r': sb.append("\\r"); break;
                case '\t': sb.append("\\t"); break;
                case '<':  sb.append("\\u003c"); break;
                default:
                    if (c < 0x20) {
                        sb.append(String.format("\\u%04x", (int) c));
                    } else {
                        sb.append(c);
                    }
            }
        }
        return sb.append('"').toString();
    }

    static List<String> languages() {
        return LANGS;
    }
}
