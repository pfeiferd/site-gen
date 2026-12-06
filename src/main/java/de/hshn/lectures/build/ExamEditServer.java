package de.hshn.lectures.build;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Local editing mode for the exam relevance (see {@link ExamRelevance}).
 *
 * <p>Serves the already built site from {@code siteDir} and adds check boxes
 * to the headings and tables of contents of the lecture pages. Unticking a
 * section writes it into the lecture's exam file under {@code contentDir}; a
 * heading that has no id yet gets one on that occasion, written into the
 * Markdown of all language versions of the page.</p>
 *
 * <p>The server listens on the loopback address only. It is a tool for the
 * author's machine, not something to deploy.</p>
 *
 * <pre>
 * java -cp … de.hshn.lectures.build.ExamEditServer &lt;contentDir&gt; &lt;siteDir&gt; [port]
 * </pre>
 *
 * <p>The pages are matched to their Markdown by position: the n-th heading of
 * the page is the n-th heading of the file. Build the site before starting the
 * server, and again after changing the structure of a page.</p>
 */
public final class ExamEditServer {

    private static final Map<String, String> TYPES = Map.ofEntries(
            Map.entry("html", "text/html; charset=utf-8"), Map.entry("js", "text/javascript; charset=utf-8"),
            Map.entry("css", "text/css; charset=utf-8"), Map.entry("json", "application/json; charset=utf-8"),
            Map.entry("svg", "image/svg+xml"), Map.entry("png", "image/png"), Map.entry("jpg", "image/jpeg"),
            Map.entry("jpeg", "image/jpeg"), Map.entry("gif", "image/gif"), Map.entry("ico", "image/x-icon"),
            Map.entry("woff2", "font/woff2"), Map.entry("wasm", "application/wasm"),
            Map.entry("pdf", "application/pdf"), Map.entry("txt", "text/plain; charset=utf-8"));

    private final Path contentDir;
    private final Path siteDir;

    ExamEditServer(Path contentDir, Path siteDir) {
        this.contentDir = contentDir.toAbsolutePath().normalize();
        this.siteDir = siteDir.toAbsolutePath().normalize();
    }

    public static void main(String[] args) throws Exception {
        Path contentDir = Path.of(args.length > 0 ? args[0] : "content");
        Path siteDir = Path.of(args.length > 1 ? args[1] : "target/website");
        int port = args.length > 2 ? Integer.parseInt(args[2]) : 8088;
        if (!Files.isRegularFile(siteDir.resolve("index.html"))) {
            System.err.println("[exam] no built site at " + siteDir + " - run \"mvn package\" first.");
            System.exit(1);
        }
        ExamEditServer app = new ExamEditServer(contentDir, siteDir);
        HttpServer server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), port), 0);
        server.createContext("/__exam/page", app::page);
        server.createContext("/__exam/save", app::save);
        server.createContext("/__exam/reset", app::reset);
        server.createContext("/", app::file);
        server.start();
        System.out.println("[exam] editing mode: http://localhost:" + port + "/  (content: " + app.contentDir + ")");
        System.out.println("[exam] stop with Ctrl+C");
    }

    /* ------------------------------------------------------------------
       Statische Dateien, HTML mit dem Schalter fuer den Bearbeitungsmodus
       ------------------------------------------------------------------ */

    private void file(HttpExchange ex) throws IOException {
        try {
            String raw = URLDecoder.decode(ex.getRequestURI().getRawPath(), StandardCharsets.UTF_8);
            Path target = siteDir.resolve(raw.replaceFirst("^/+", "")).normalize();
            if (!target.startsWith(siteDir)) {
                send(ex, 403, "text/plain; charset=utf-8", "Forbidden".getBytes(StandardCharsets.UTF_8));
                return;
            }
            if (Files.isDirectory(target)) {
                target = target.resolve("index.html");
            }
            if (!Files.isRegularFile(target)) {
                send(ex, 404, "text/plain; charset=utf-8", "Not found".getBytes(StandardCharsets.UTF_8));
                return;
            }
            String name = target.getFileName().toString();
            String ext = name.contains(".") ? name.substring(name.lastIndexOf('.') + 1).toLowerCase() : "";
            byte[] body = Files.readAllBytes(target);
            if (ext.equals("html")) {
                body = withEditing(new String(body, StandardCharsets.UTF_8)).getBytes(StandardCharsets.UTF_8);
            }
            ex.getResponseHeaders().set("Cache-Control", "no-store");
            send(ex, 200, TYPES.getOrDefault(ext, "application/octet-stream"), body);
        } catch (RuntimeException e) {
            send(ex, 500, "text/plain; charset=utf-8", String.valueOf(e).getBytes(StandardCharsets.UTF_8));
        }
    }

    /** Switches the page to editing: the flag first, then exam.js unless the page loads it anyway. */
    private static String withEditing(String html) {
        String flag = "<script>window.EXAM_EDIT=true;</script>";
        int head = html.indexOf("<head>");
        html = head >= 0 ? html.substring(0, head + 6) + flag + html.substring(head + 6) : flag + html;
        // Nur ein echtes <script src=…>: der Name steht auch in einem Kommentar jeder Seite.
        if (!html.matches("(?s).*<script[^>]+js/exam\\.js.*")) {
            int end = html.lastIndexOf("</body>");
            String script = "<script src=\"/js/exam.js\"></script>";
            html = end >= 0 ? html.substring(0, end) + script + html.substring(end) : html + script;
        }
        return html;
    }

    /* ------------------------------------------------------------------
       Daten einer Seite lesen und Aenderungen speichern
       ------------------------------------------------------------------ */

    /** The Markdown file and lecture folder behind a page of the site. */
    private record Source(Path lectureDir, Path file) {
    }

    /** {@code [<lecture>/]<lang>/<page>.html} → {@code content/[<lecture>/]<lang>/<page>.md}. */
    private Source source(String sitePath) throws IOException {
        String p = sitePath.replaceFirst("^/+", "").replaceFirst("[?#].*$", "");
        if (p.endsWith("/") || p.isEmpty()) {
            p += "index.html";
        }
        if (!p.matches("([A-Za-z0-9_.-]+/){1,2}[A-Za-z0-9_.-]+\\.html") || p.contains("..")) {
            throw new IOException("Not a lecture page: " + sitePath);
        }
        Path file = contentDir.resolve(p.substring(0, p.length() - ".html".length()) + ".md").normalize();
        Path langDir = file.getParent();
        if (!file.startsWith(contentDir) || !Files.isRegularFile(file)
                || !ExamRelevance.languages().contains(langDir.getFileName().toString())) {
            throw new IOException("No Markdown source for " + sitePath);
        }
        return new Source(langDir.getParent(), file);
    }

    private synchronized void page(HttpExchange ex) throws IOException {
        try {
            Map<String, String> q = form(ex.getRequestURI().getRawQuery());
            json(ex, 200, pageJson(source(q.getOrDefault("path", "")), List.of()));
        } catch (IOException | RuntimeException e) {
            json(ex, 400, "{\"ok\":false,\"error\":" + ExamRelevance.quote(String.valueOf(e.getMessage())) + "}");
        }
    }

    /**
     * POST, form encoded: {@code path}, {@code variant}, {@code add} and
     * {@code remove} – comma-separated positions of headings on the page that
     * become not relevant or relevant again. Any change makes the page a page
     * with information; {@code info=on} does so without a change, and
     * {@code resetPage=1} takes the page back to "no statement" (its sections
     * leave the selection).
     */
    private synchronized void save(HttpExchange ex) throws IOException {
        try {
            Map<String, String> f = post(ex);
            Source src = source(f.getOrDefault("path", ""));
            String variant = f.getOrDefault("variant", "");
            if (!ExamRelevance.variants(src.lectureDir()).contains(variant)) {
                throw new IOException("Unknown variant: " + variant);
            }
            List<Integer> add = ordinals(f.get("add"));
            List<Integer> remove = ordinals(f.get("remove"));
            boolean resetPage = "1".equals(f.get("resetPage"));
            boolean mark = !resetPage && (!add.isEmpty() || !remove.isEmpty() || "on".equals(f.get("info")));
            // Die erste Ueberschrift steht fuer die Seite und braucht dann eine Kennung.
            List<Integer> need = new ArrayList<>(add);
            if (mark && !need.contains(0)) {
                need.add(0);
            }
            List<String> notes = ExamRelevance.ensureIds(src.lectureDir(), src.file(), need);
            List<ExamRelevance.Heading> hs = ExamRelevance.headings(TextIO.read(src.file()));
            Path examFile = ExamRelevance.examFile(src.lectureDir(), variant);
            ExamRelevance.Selection sel = ExamRelevance.load(examFile);
            if (resetPage) {
                for (ExamRelevance.Heading h : hs) {
                    if (h.sid() != null) {
                        sel.excluded().remove(h.sid());
                        sel.info().remove(h.sid());
                    }
                }
            } else {
                for (int ord : add) {
                    sel.excluded().add(hs.get(ord).sid());
                }
                for (int ord : remove) {
                    if (ord >= 0 && ord < hs.size() && hs.get(ord).sid() != null) {
                        sel.excluded().remove(hs.get(ord).sid());
                    }
                }
                if (mark && !hs.isEmpty()) {
                    sel.info().add(hs.get(0).sid());
                }
            }
            ExamRelevance.save(examFile, sel, ExamRelevance.allIds(src.lectureDir()));
            json(ex, 200, pageJson(src, notes));
        } catch (IOException | RuntimeException e) {
            json(ex, 400, "{\"ok\":false,\"error\":" + ExamRelevance.quote(String.valueOf(e.getMessage())) + "}");
        }
    }

    /**
     * POST, form encoded: {@code path} (any page of the lecture),
     * {@code confirm=yes} and optionally {@code variant}. Removes the selection
     * of the whole lecture – of that variant, or of all without the parameter.
     * The page asks before it sends this.
     */
    private synchronized void reset(HttpExchange ex) throws IOException {
        try {
            Map<String, String> f = post(ex);
            if (!"yes".equals(f.get("confirm"))) {
                throw new IOException("Not confirmed");
            }
            Source src = source(f.getOrDefault("path", ""));
            String variant = f.get("variant");     // fehlt = alle Fassungen
            if (variant != null && !ExamRelevance.variants(src.lectureDir()).contains(variant)) {
                throw new IOException("Unknown variant: " + variant);
            }
            ExamRelevance.reset(src.lectureDir(), variant);
            System.out.println("[exam] selection reset for " + src.lectureDir()
                    + (variant == null ? " (all variants)" : " (variant \"" + variant + "\")"));
            json(ex, 200, pageJson(src, List.of()));
        } catch (IOException | RuntimeException e) {
            json(ex, 400, "{\"ok\":false,\"error\":" + ExamRelevance.quote(String.valueOf(e.getMessage())) + "}");
        }
    }

    private static Map<String, String> post(HttpExchange ex) throws IOException {
        if (!"POST".equals(ex.getRequestMethod())) {
            throw new IOException("POST expected");
        }
        return form(new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
    }

    private static List<Integer> ordinals(String csv) {
        List<Integer> result = new ArrayList<>();
        if (csv != null) {
            for (String part : csv.split(",")) {
                if (!part.isBlank()) {
                    result.add(Integer.parseInt(part.trim()));
                }
            }
        }
        return new ArrayList<>(new LinkedHashSet<>(result));
    }

    /** The lecture data of {@link ExamRelevance#dataJson} plus the headings of the page. */
    private String pageJson(Source src, List<String> notes) throws IOException {
        StringBuilder sb = new StringBuilder("{\"ok\":true,\"data\":");
        sb.append(ExamRelevance.dataJson(src.lectureDir(), ExamRelevance.shown(contentDir, src.lectureDir()))).append(",\"headings\":[");
        int n = 0;
        for (ExamRelevance.Heading h : ExamRelevance.headings(TextIO.read(src.file()))) {
            sb.append(n++ > 0 ? "," : "").append("{\"level\":").append(h.level())
                    .append(",\"sid\":").append(h.sid() == null ? "null" : ExamRelevance.quote(h.sid()))
                    .append(",\"title\":").append(ExamRelevance.quote(h.title())).append('}');
        }
        sb.append("],\"notes\":[");
        for (int i = 0; i < notes.size(); i++) {
            sb.append(i > 0 ? "," : "").append(ExamRelevance.quote(notes.get(i)));
        }
        return sb.append("]}").toString();
    }

    private static Map<String, String> form(String encoded) {
        Map<String, String> result = new LinkedHashMap<>();
        if (encoded != null) {
            for (String pair : encoded.split("&")) {
                int eq = pair.indexOf('=');
                if (eq > 0) {
                    result.put(URLDecoder.decode(pair.substring(0, eq), StandardCharsets.UTF_8),
                            URLDecoder.decode(pair.substring(eq + 1), StandardCharsets.UTF_8));
                }
            }
        }
        return result;
    }

    private static void json(HttpExchange ex, int status, String body) throws IOException {
        ex.getResponseHeaders().set("Cache-Control", "no-store");
        send(ex, status, "application/json; charset=utf-8", body.getBytes(StandardCharsets.UTF_8));
    }

    private static void send(HttpExchange ex, int status, String type, byte[] body) throws IOException {
        ex.getResponseHeaders().set("Content-Type", type);
        ex.sendResponseHeaders(status, body.length);
        try (OutputStream out = ex.getResponseBody()) {
            out.write(body);
        }
    }
}
