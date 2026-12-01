/**
 * `npm run build:static` — build the website as plain files for any web host, with no Node.js.
 *
 * Produces `out/`: one .html per page plus CSS, JS, images and a ready-made .htaccess. Upload
 * everything inside out/ to public_html and the website is live. See docs/HOST-STATIC.md.
 *
 * What this does that a bare `next build` cannot:
 *   1. Sets STATIC_EXPORT=1, which switches next.config.ts to `output: "export"`.
 *   2. Hides src/app/api while building. A folder of files has no server, so /api/revalidate
 *      (which the admin panel pings after a save) cannot exist — Next refuses to export a route
 *      that reads the request. It is always put back, even if the build fails.
 *   3. Copies scripts/website.htaccess into out/.htaccess (pretty URLs, caching, compression).
 *
 * Content is frozen at build time: whatever the CMS returns now is baked into the HTML. After
 * changing packages, prices, photos or settings in the admin panel, run this again and re-upload.
 */
import { spawnSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, readdirSync, renameSync, rmSync, statSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const APP = join(ROOT, "src", "app");
const PARK = join(ROOT, "src", ".parked-while-building");
const OUT = join(ROOT, "out");
const DIST = join(ROOT, "dist");
const ZIP = join(DIST, "website.zip");
const HTACCESS = join(ROOT, "scripts", "website.htaccess");

/** Moved out of src/app for the duration of the build; each needs a running server. */
const PARKED = ["api"];

/**
 * Where the finished site lives. The build bakes these in, so they must be the PUBLIC addresses,
 * never a local one — `npm run build` is a production build, whatever .env.local happens to say.
 *
 * SITE  — the website itself (canonical links, sitemap).
 * ADMIN — the panel inside it: the build reads packages, prices and photos from here, and the
 *         contact form posts enquiries here from the visitor's browser.
 *
 * Change these two lines if the domain ever changes (and `url` in src/data/site.ts with them).
 */
const SITE = "https://reeyantripholidays.com";
const ADMIN = `${SITE}/admin`;

const log = (message) => console.log(`\n\u001b[36m[build]\u001b[0m ${message}`);

function measure(dir) {
  let bytes = 0;
  let files = 0;
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) {
      const inner = measure(path);
      bytes += inner.bytes;
      files += inner.files;
    } else if (entry.isFile()) {
      bytes += statSync(path).size;
      files += 1;
    }
  }
  return { bytes, files };
}

function park() {
  mkdirSync(PARK, { recursive: true });
  for (const name of PARKED) {
    if (existsSync(join(APP, name))) renameSync(join(APP, name), join(PARK, name));
  }
}

function unpark() {
  if (!existsSync(PARK)) return;
  for (const name of readdirSync(PARK)) {
    rmSync(join(APP, name), { recursive: true, force: true });
    renameSync(join(PARK, name), join(APP, name));
  }
  rmSync(PARK, { recursive: true, force: true });
}

/**
 * The addresses this build bakes in.
 *
 * They are forced here rather than left to .env files on purpose. The content is read ONCE, now,
 * and frozen into the HTML, and `.env.local` on a developer's machine points at a local admin for
 * `npm run dev` — picking that up would quietly ship a site whose contact form posts to
 * 127.0.0.1 and whose prices came from a laptop. Passing them in the environment beats every
 * .env file in Next, so the production build is always the production build.
 *
 * Overridable for one run when you really mean it:
 *   CMS_API_URL=http://127.0.0.1:8095 NEXT_PUBLIC_CMS_API_URL=http://127.0.0.1:8095 npm run build
 */
const buildEnv = {
  ...process.env,
  STATIC_EXPORT: "1",
  CMS_API_URL: process.env.CMS_API_URL?.trim() || ADMIN,
  NEXT_PUBLIC_CMS_API_URL: process.env.NEXT_PUBLIC_CMS_API_URL?.trim() || ADMIN,
};

log(`Content and enquiries: ${buildEnv.CMS_API_URL}`);
if (buildEnv.CMS_API_URL !== ADMIN) {
  console.log(`            \u001b[33m(not the live address ${ADMIN} — this build is for testing)\u001b[0m`);
}

// A leftover parked folder means an earlier run was killed mid-build — put it back first.
unpark();
park();

let status = 1;
try {
  rmSync(OUT, { recursive: true, force: true });
  log("Building the website as plain files…");
  status =
    spawnSync("npx", ["next", "build", "--webpack"], {
      cwd: ROOT,
      stdio: "inherit",
      env: buildEnv,
    }).status ?? 1;
} finally {
  unpark();
}

if (status !== 0) {
  log("\u001b[31mBuild failed — out/ was not created.\u001b[0m");
  process.exit(status);
}

if (!existsSync(OUT)) {
  log('\u001b[31mBuild finished but out/ is missing. Is output: "export" active in next.config.ts?\u001b[0m');
  process.exit(1);
}

cpSync(HTACCESS, join(OUT, ".htaccess"));

/**
 * The PHP admin panel goes in at out/admin, so one folder holds the whole product and the upload is
 * a single zip. Apache serves the static pages and runs the PHP in /admin from the same web root.
 *
 * Taken from dist/backend-flat.zip (built by scripts/package-backend.sh), which is the one-folder
 * layout: index.php at the top, and app/ bin/ config/ database/ storage/ beside it, kept unreachable
 * by admin/.htaccess. It never contains a .env, logs or uploaded photos.
 *
 * NOTE for whoever uploads this: extract it OVER the existing public_html, never empty that folder
 * first. The live admin/.env and every photo in admin/uploads/ exist only on the server — they are
 * not in this zip, and emptying public_html destroys them.
 */
function embedAdmin() {
  const built = spawnSync("sh", [join(ROOT, "scripts", "package-backend.sh")], { cwd: ROOT, stdio: "pipe" });
  const flatZip = join(DIST, "backend-flat.zip");
  if (built.status !== 0 || !existsSync(flatZip)) {
    log("\u001b[33mCould not build the admin panel — out/ has the website only.\u001b[0m");
    if (built.stderr?.length) console.log(String(built.stderr).trim());
    return false;
  }
  const adminDir = join(OUT, "admin");
  mkdirSync(adminDir, { recursive: true });
  const unzipped = spawnSync("unzip", ["-qo", flatZip, "-d", adminDir], { stdio: "inherit" });
  if (unzipped.status !== 0 || !existsSync(join(adminDir, "index.php"))) {
    log("\u001b[33mCould not unpack the admin panel into out/admin.\u001b[0m");
    return false;
  }
  return true;
}

const admin = embedAdmin();

/**
 * One zip to upload instead of ~230 separate files. Zipped from INSIDE out/ so the files sit at the
 * top of the archive: extracting it in public_html puts index.html straight there, not inside an
 * "out" folder. `.` includes the dotfiles, which matters — .htaccess is what makes the pretty URLs
 * work, and a website without it 404s on every package page.
 */
mkdirSync(DIST, { recursive: true });
rmSync(ZIP, { force: true });
const zipped = spawnSync("zip", ["-r", "-q", "-X", ZIP, "."], { cwd: OUT, stdio: "inherit" });

const { bytes, files } = measure(OUT);
const pages = readdirSync(OUT, { recursive: true }).filter((f) => String(f).endsWith(".html")).length;
const summary = `Done — ${pages} pages, ${files} files, ${(bytes / 1024 / 1024).toFixed(1)} MB.`;

if (zipped.status === 0 && existsSync(ZIP)) {
  log(
    `${summary}  Admin panel included: ${admin ? "yes, at /admin" : "NO — website only"}\n` +
      `            Upload this ONE file and extract it in public_html:\n` +
      `            \u001b[1m${ZIP}\u001b[0m (${(statSync(ZIP).size / 1024 / 1024).toFixed(1)} MB)\n` +
      `            \u001b[33mExtract it OVER public_html. Never empty that folder first —\n` +
      `            admin/.env and the photos in admin/uploads/ live only on the server.\u001b[0m`,
  );
} else {
  log(`${summary}\n            Could not make the zip — upload everything inside out/ instead (including .htaccess).`);
}
