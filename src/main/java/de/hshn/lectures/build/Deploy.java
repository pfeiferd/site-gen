package de.hshn.lectures.build;

import java.io.IOException;
import java.nio.file.Path;
import java.util.Map;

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

    static boolean isTrue(String value) {
        return value != null && value.trim().equalsIgnoreCase("true");
    }
}
