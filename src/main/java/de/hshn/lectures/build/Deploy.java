package de.hshn.lectures.build;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.regex.Pattern;
import java.util.stream.Stream;

/**
 * Tells a build for delivery from a local build, and with it what becomes of the
 * pages marked {@code neverDeploy=true}: locally they are generated like any other
 * page - with a banner saying that they are internal -, in a delivery build they
 * are left out exactly as if they carried {@code publish=false}.
 *
 * <p>A build counts as a delivery build if
 * <ul>
 *   <li>the environment variable {@code SITE_DEPLOY} is {@code true} (and not if it
 *       is {@code false} - the explicit setting always wins), or</li>
 *   <li>{@code SITE_DEPLOY} is not set and the build runs in a CI system: the
 *       variable {@code CI} is {@code true}, which GitHub Actions, GitLab CI and
 *       most others set by themselves.</li>
 * </ul>
 * So a workflow that delivers the site needs no change to keep internal pages
 * back; forgetting a switch cannot publish them.</p>
 *
 * <p>Pages generated locally carry {@link #MARKER} in their HTML. A delivery
 * workflow can - and should - refuse to deliver a site in which the marker
 * occurs: {@code grep -rl 'name="never-deploy"' <site>}.</p>
 */
final class Deploy {

    /** Front-matter / meta.properties key that marks a page as internal. */
    static final String NEVER_DEPLOY = "neverDeploy";

    /** What the templates write into the head of an internal page. */
    static final String MARKER = "<meta name=\"never-deploy\" content=\"true\">";

    private Deploy() {
    }

    static boolean isDeployBuild() {
        return isDeployBuild(System.getenv());
    }

    static boolean isDeployBuild(Map<String, String> env) {
        String explicit = env.get("SITE_DEPLOY");
        if (explicit != null && !explicit.isBlank()) {
            return explicit.trim().equalsIgnoreCase("true");
        }
        String ci = env.get("CI");
        return ci != null && ci.trim().equalsIgnoreCase("true");
    }

    /**
     * Is the folder {@code dir} - a lecture, a static app or a language folder - held
     * back as a whole in this build? That is the case in a delivery build if its
     * {@code meta.properties}, or the site-wide one in {@code contentDir}, says
     * {@code neverDeploy=true}. Then nothing of the folder may reach the site: neither
     * its pages (see {@link MetaMerge}) nor what the build adds on its own - redirects,
     * images, demos, exam data.
     */
    static boolean isWithheldFolder(Path contentDir, Path dir) throws IOException {
        if (!isDeployBuild()) {
            return false;
        }
        return isTrue(MetaMerge.loadMap(dir.resolve("meta.properties")).get(NEVER_DEPLOY))
                || isTrue(MetaMerge.loadMap(contentDir.resolve("meta.properties")).get(NEVER_DEPLOY));
    }

    /**
     * Is the content file {@code file} held back in this build? That is the case in a
     * delivery build if {@code neverDeploy=true} stands in a {@code meta.properties} from
     * its folder up to {@code contentDir} or, for a page, in its own front matter. Then
     * its figures must not be rendered either: they end up outside the lecture's folder
     * ({@code images/plantuml}, {@code images/tikz}), under names that can be guessed.
     */
    static boolean isWithheldFile(Path contentDir, Path file) throws IOException {
        if (!isDeployBuild()) {
            return false;
        }
        for (Path d = file.getParent(); d != null && d.startsWith(contentDir); d = d.getParent()) {
            if (isTrue(MetaMerge.loadMap(d.resolve("meta.properties")).get(NEVER_DEPLOY))) {
                return true;
            }
        }
        if (!file.getFileName().toString().endsWith(".md")) {
            return false;
        }
        Map<String, String> frontMatter = new LinkedHashMap<>();
        MetaMerge.parseInto(FrontMatter.split(TextIO.read(file))[0], frontMatter);
        return isTrue(frontMatter.get(NEVER_DEPLOY));
    }

    /**
     * Removes what an earlier local build rendered for {@code file} below
     * {@code outputDir}: {@code <page>-<n>.svg} for a page, {@code <name>.svg} for a
     * standalone figure.
     */
    static void deleteFigures(Path contentDir, Path file, Path outputDir) throws IOException {
        String name = file.getFileName().toString();
        int dot = name.lastIndexOf('.');
        Path dir = outputDir.resolve(contentDir.relativize(file).toString()).getParent();
        if (dot < 0 || !Files.isDirectory(dir)) {
            return;
        }
        String number = name.endsWith(".md") ? "-\\d+" : "";
        Pattern figure = Pattern.compile(Pattern.quote(name.substring(0, dot)) + number + "\\.svg");
        try (Stream<Path> files = Files.list(dir)) {
            for (Path f : files.filter(p -> figure.matcher(p.getFileName().toString()).matches()).toList()) {
                Files.delete(f);
            }
        }
    }

    static boolean isTrue(String value) {
        return value != null && value.trim().equalsIgnoreCase("true");
    }
}
