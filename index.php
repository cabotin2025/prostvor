<?php
// index.php - Главная точка входа
require_once 'config/app.php';

// Определяем запрашиваемую страницу
$path = $_SERVER['REQUEST_URI'];
$path = parse_url($path, PHP_URL_PATH);
$path = ltrim($path, '/');

// Если это API запрос, перенаправляем
if (strpos($path, 'api/') === 0) {
    require_once 'api/v1/index.php';
    exit;
}

// Если запрашивают конкретную HTML страницу
if (!empty($path) && $path !== 'index.html') {
    $page = str_replace('.html', '', $path);
    $file = __DIR__ . '/pages/' . $page . '.html';
    
    if (file_exists($file)) {
        readfile($file);
        exit;
    }
}

// По умолчанию - главная страница
readfile(__DIR__ . '/pages/index.html');
?>