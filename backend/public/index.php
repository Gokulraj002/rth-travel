<?php

declare(strict_types=1);

/*
 * Front controller — every request to the admin/API subdomain lands here (see .htaccess).
 *
 * Normally the document root is this `public/` (or `public_html/`) folder, and app/, config/,
 * storage/ and .env sit one level above it, outside the web root. That is the layout to aim for.
 *
 * Some hosts, though, point the subdomain's document root at the folder that *contains*
 * public_html, and the only way to serve the panel there is to move these files up a level — which
 * puts app/ beside index.php instead of above it. So look in both places rather than failing with a
 * blank page. In that flat layout the private folders are inside the web root, and .htaccess is the
 * only thing keeping them unreachable: keep its `app|bin|config|database|storage` deny rule intact.
 */

define('PUBLIC_PATH', __DIR__);
require (is_file(dirname(__DIR__) . '/app/bootstrap.php') ? dirname(__DIR__) : __DIR__) . '/app/bootstrap.php';

use App\Core\Flash;
use App\Core\Request;
use App\Core\Router;
use App\Core\Session;

$request = new Request();
$isApi = str_starts_with($request->path(), '/api/');

// Security headers for every response.
header('X-Content-Type-Options: nosniff');
header('Referrer-Policy: strict-origin-when-cross-origin');
header('X-Frame-Options: DENY');
header('Permissions-Policy: camera=(), microphone=(), geolocation=()');

if (!$isApi) {
    // Admin pages: sessions, no caching, strict CSP (all assets are self-hosted).
    Session::start();
    Flash::age();
    header('Cache-Control: no-store, max-age=0');
    // Image previews also come from the website (WEBSITE_URL), which may be plain http:// in local dev.
    $siteOrigin = '';
    $siteUrl = (string) App\Core\Env::get('WEBSITE_URL', '');
    if (preg_match('#^https?://[a-z0-9.\-]+(:\d+)?#i', $siteUrl, $m)) {
        $siteOrigin = ' ' . $m[0];
    }
    header("Content-Security-Policy: default-src 'self'; img-src 'self' data: https:{$siteOrigin}; style-src 'self' 'unsafe-inline'; script-src 'self'; font-src 'self' data:; connect-src 'self'; frame-ancestors 'none'; base-uri 'self'; form-action 'self'");
}

$router = new Router();
require APP_PATH . '/routes.php'; // APP_PATH, not a path guess — see the note at the top of this file.
$router->dispatch($request);
