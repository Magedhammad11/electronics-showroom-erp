<?php

/*
| Local static server router for the Flutter Web build (used by start-app.bat):
|   cd app/build/web && php -S 127.0.0.1:5000 ../../../deploy/local/spa-router.php
|
| - Serves the built files with correct MIME types and `Cache-Control: no-cache`, so the
|   browser always picks up a fresh build (no stale main.dart.js / missing icon font).
| - Falls back to index.html for app routes.
*/

$root = getcwd();
$path = urldecode(parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?: '/');
$file = realpath($root.str_replace('/', DIRECTORY_SEPARATOR, $path));

$types = [
    'html' => 'text/html; charset=utf-8', 'js' => 'application/javascript', 'mjs' => 'application/javascript',
    'json' => 'application/json', 'map' => 'application/json', 'wasm' => 'application/wasm',
    'css' => 'text/css', 'svg' => 'image/svg+xml', 'png' => 'image/png', 'jpg' => 'image/jpeg',
    'jpeg' => 'image/jpeg', 'gif' => 'image/gif', 'webp' => 'image/webp', 'ico' => 'image/x-icon',
    'otf' => 'font/otf', 'ttf' => 'font/ttf', 'woff' => 'font/woff', 'woff2' => 'font/woff2',
    'frag' => 'application/octet-stream', 'bin' => 'application/octet-stream', 'txt' => 'text/plain; charset=utf-8',
];

if ($path === '/' || $file === false || ! is_file($file) || ! str_starts_with($file, realpath($root))) {
    $file = $root.DIRECTORY_SEPARATOR.'index.html';
}

$ext = strtolower(pathinfo($file, PATHINFO_EXTENSION));
header('Content-Type: '.($types[$ext] ?? (mime_content_type($file) ?: 'application/octet-stream')));
header('Content-Length: '.filesize($file));
header('Cache-Control: no-cache, must-revalidate');
readfile($file);

return true;
