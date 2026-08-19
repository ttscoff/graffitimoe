<?php

declare(strict_types=1);

if (!function_exists('e')) {
    function e(mixed $value): string
    {
        return htmlspecialchars((string) $value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }
}

/**
 * Public asset URL with mtime cache-buster (e.g. /assets/style.css?v=1712345678).
 */
if (!function_exists('asset_url')) {
    function asset_url(string $path): string
    {
        $path = '/' . ltrim($path, '/');
        $file = dirname(__DIR__) . '/public' . $path;
        $version = is_file($file) ? (string) filemtime($file) : '0';
        return $path . '?v=' . rawurlencode($version);
    }
}

/**
 * Absolute path to a file under public/.
 */
function public_asset_path(string $path): string
{
    return dirname(__DIR__) . '/public/' . ltrim($path, '/');
}

/**
 * Map a gray RGB value to one of five theme shade variables.
 */
function spray_svg_shade_var(int $r, int $g, int $b): string
{
    $lum = ($r * 299 + $g * 587 + $b * 114) / 1000;
    if ($lum >= 200) {
        return '--spray-s1';
    }
    if ($lum >= 165) {
        return '--spray-s2';
    }
    if ($lum >= 125) {
        return '--spray-s3';
    }
    if ($lum >= 75) {
        return '--spray-s4';
    }

    return '--spray-s5';
}

/**
 * Replace gray fills in a spray SVG with CSS shade variables.
 */
function theme_spray_fills(string $svgInner): string
{
    $themed = preg_replace_callback(
        '/fill:rgb\((\d+),(\d+),(\d+)\)/',
        static function (array $m): string {
            $var = spray_svg_shade_var((int) $m[1], (int) $m[2], (int) $m[3]);

            return 'fill:var(' . $var . ')';
        },
        $svgInner,
    );
    if ($themed === null) {
        return $svgInner;
    }

    $themed = preg_replace(
        '/style="fill-rule:nonzero;"/',
        'style="fill:var(--spray-s5);fill-rule:nonzero;"',
        $themed,
    );

    return $themed ?? $svgInner;
}

function spray_svg_view_box(): string
{
    static $viewBox = null;
    if ($viewBox !== null) {
        return $viewBox;
    }

    $viewBox = '0 0 400 400';
    $file = public_asset_path('assets/spray.svg');
    if (is_file($file)) {
        $svg = file_get_contents($file);
        if ($svg !== false && preg_match('/\bviewBox="([^"]+)"/', $svg, $match) === 1) {
            $viewBox = $match[1];
        }
    }

    return $viewBox;
}

/**
 * Built-in fallback spray symbol when public/assets/spray.svg is absent.
 */
function spray_svg_fallback_symbol(string $symbolId): string
{
    return '<symbol id="' . e($symbolId) . '" viewBox="0 0 400 400">'
        . '<g>'
        . '<path fill="var(--spray-s5, currentColor)" d="M 52 108 C 28 58, 98 22, 168 34 C 248 48, 312 92, 322 158 C 332 228, 292 288, 218 302 C 148 316, 72 282, 48 218 C 32 168, 38 128, 52 108 Z"/>'
        . '<path fill="var(--spray-s4, currentColor)" d="M 176 288 C 168 288, 162 322, 166 362 C 170 396, 182 404, 190 396 C 198 386, 194 338, 190 298 C 188 286, 182 284, 176 288 Z"/>'
        . '<path fill="var(--spray-s3, currentColor)" d="M 232 276 C 226 276, 222 308, 226 346 C 230 372, 238 380, 244 372 C 250 360, 246 318, 242 284 C 240 276, 236 274, 232 276 Z"/>'
        . '<path fill="var(--spray-s2, currentColor)" d="M 132 268 C 128 268, 124 302, 128 352 C 132 388, 140 396, 146 386 C 152 372, 146 318, 140 278 C 138 268, 134 266, 132 268 Z"/>'
        . '<circle fill="var(--spray-s1, currentColor)" cx="268" cy="118" r="9"/>'
        . '<circle fill="var(--spray-s1, currentColor)" cx="298" cy="168" r="6"/>'
        . '<circle fill="var(--spray-s1, currentColor)" cx="88" cy="148" r="7"/>'
        . '</g>'
        . '</symbol>';
}

/**
 * One reusable spray symbol for the /add page backdrop.
 *
 * Drop your art at public/assets/spray.svg. Gray fills are bucketed into
 * var(--spray-s1) … var(--spray-s5) at render time. Each .page-spray wrapper
 * sets --spray-color; shades derive from it in CSS.
 */
function spray_svg_symbol_markup(string $symbolId = 'spray-burst'): string
{
    $file = public_asset_path('assets/spray.svg');
    if (is_file($file)) {
        $svg = file_get_contents($file);
        if ($svg !== false && preg_match('/<svg\b([^>]*)>(.*)<\/svg>/is', $svg, $matches) === 1) {
            $viewBox = spray_svg_view_box();
            $inner = theme_spray_fills($matches[2]);

            return '<symbol id="' . e($symbolId) . '" viewBox="' . e($viewBox) . '">' . $inner . '</symbol>';
        }
    }

    return spray_svg_fallback_symbol($symbolId);
}

function spray_svg_instance(string $symbolId = 'spray-burst'): string
{
    $viewBox = spray_svg_view_box();

    return '<svg class="spray-svg" viewBox="' . e($viewBox)
        . '" aria-hidden="true" focusable="false"><use href="#' . e($symbolId) . '"/></svg>';
}

/**
 * Render the /add page.
 *
 * @param array<string, mixed> $vars
 */
function render_add(array $vars): string
{
    ob_start();
    extract($vars);
    require __DIR__ . '/views/add.php';
    return (string) ob_get_clean();
}

/**
 * Render the admin page.
 *
 * @param array<string, mixed> $vars
 */
function render_admin(array $vars): string
{
    ob_start();
    extract($vars);
    require __DIR__ . '/views/admin.php';
    return (string) ob_get_clean();
}

/**
 * Render the admin login page.
 *
 * @param array<string, mixed> $vars
 */
function render_admin_login(array $vars): string
{
    ob_start();
    extract($vars);
    require __DIR__ . '/views/admin_login.php';
    return (string) ob_get_clean();
}

/**
 * Render the light solo spray page at /id/{id}.
 *
 * @param array<string, mixed> $vars
 */
function render_id(array $vars): string
{
    ob_start();
    extract($vars);
    require __DIR__ . '/views/id.php';
    return (string) ob_get_clean();
}
