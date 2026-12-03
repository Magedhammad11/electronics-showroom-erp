<?php

/*
| Local API server router (used by start-backend.bat instead of `artisan serve`):
|   cd backend/public && php -S 127.0.0.1:8000 ../../deploy/local/api-router.php
|
| Same as Laravel's built-in server, plus CORS headers on uploaded images in /storage so the
| Flutter Web app (another origin, e.g. :5000) can draw them. In production Nginx does this.
*/

$publicPath = getcwd();
$uri = urldecode(parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?: '/');
$file = $publicPath.str_replace('/', DIRECTORY_SEPARATOR, $uri);

if ($uri !== '/' && is_file($file)) {
    if (! str_starts_with($uri, '/storage/')) {
        return false; // other static files: let the built-in server handle them
    }

    // Never serve anything outside public/storage (path traversal guard).
    $real = realpath($file);
    $storageRoot = realpath($publicPath.DIRECTORY_SEPARATOR.'storage');
    if ($real === false || $storageRoot === false || ! str_starts_with($real, $storageRoot)) {
        http_response_code(404);

        return true;
    }

    header('Access-Control-Allow-Origin: *');
    header('Content-Type: '.(mime_content_type($real) ?: 'application/octet-stream'));
    header('Content-Length: '.filesize($real));
    header('Cache-Control: public, max-age=604800');
    readfile($real);

    return true;
}

require_once $publicPath.DIRECTORY_SEPARATOR.'index.php';
