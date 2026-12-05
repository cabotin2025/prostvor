<?php
// public/index.php

error_reporting(E_ALL);
ini_set('display_errors', 1);

$request = $_SERVER['REQUEST_URI'];
$request = strtok($request, '?');
$request = ltrim($request, '/');

// Обработка старых URL с .html
if (preg_match('/^(.*)\.html$/', $request, $matches)) {
    $request = $matches[1];
}

// ===== API РОУТИНГ =====
if (strpos($request, 'api/') === 0) {
    // Путь к API файлу
    $apiFile = __DIR__ . '/../' . $request . '.php';
    
    if (file_exists($apiFile)) {
        require $apiFile;
        exit;
    }
    
    // Пробуем альтернативный путь (без .php в URL)
    $apiFileAlt = __DIR__ . '/../' . $request;
    if (file_exists($apiFileAlt)) {
        require $apiFileAlt;
        exit;
    }
    
    header("HTTP/1.0 404 Not Found");
    header('Content-Type: application/json');
    echo json_encode(['success' => false, 'message' => 'API endpoint not found: ' . $request]);
    exit;
}

// Разрешаем доступ к HTML файлам в templates
if (strpos($request, 'templates/') === 0) {
    $templateFile = __DIR__ . '/../' . $request;
    if (file_exists($templateFile) && is_file($templateFile)) {
        header('Content-Type: text/html');
        readfile($templateFile);
        exit;
    }
}

// Статические файлы
$staticExtensions = ['css', 'js', 'svg', 'png', 'jpg', 'jpeg', 'gif', 'ico', 'webp', 'woff', 'woff2', 'ttf'];
$ext = pathinfo($request, PATHINFO_EXTENSION);

if (in_array($ext, $staticExtensions)) {
    $staticFile = __DIR__ . '/' . $request;
    if (file_exists($staticFile) && is_file($staticFile)) {
        $mimeTypes = [
            'css' => 'text/css',
            'js' => 'application/javascript',
            'svg' => 'image/svg+xml',
            'png' => 'image/png',
            'jpg' => 'image/jpeg',
            'jpeg' => 'image/jpeg',
            'gif' => 'image/gif',
            'ico' => 'image/x-icon',
            'webp' => 'image/webp'
        ];
        
        header("Content-Type: " . ($mimeTypes[$ext] ?? 'application/octet-stream'));
        header("Cache-Control: public, max-age=86400");
        readfile($staticFile);
        exit;
    }
}

// Определяем страницу
$page = $request ?: 'home';

$pageMap = [
    'home' => 'home.html',
    'enter-reg' => 'enter-reg.html',
    'agreement' => 'agreement.html',
    'projects' => 'projects.html',
    'how-it-works' => 'how-it-works.html',
    'news' => 'news.html',
    'ideas' => 'ideas.html',
    'resources' => 'resources.html',
    'events' => 'events.html',
    'services' => 'services.html',
    'actors' => 'actors.html',
    'clubs' => 'clubs.html',
    'topics' => 'topics.html',
    'project-main' => 'project-main.html'
];

$contentFile = $pageMap[$page] ?? null;

if (!$contentFile) {
    $directFile = __DIR__ . '/../pages_content/' . $page . '.html';
    if (file_exists($directFile)) {
        $contentFile = $page . '.html';
    }
}

if (!$contentFile) {
    header("HTTP/1.0 404 Not Found");
    $contentFile = '404.html';
}

$contentPath = __DIR__ . '/../pages_content/' . $contentFile;

if (!file_exists($contentPath)) {
    header("HTTP/1.0 404 Not Found");
    echo "<h1>404 - Страница не найдена</h1>";
    echo "<p>Страница '$page' не найдена</p>";
    echo "<p><a href='/'>Вернуться на главную</a></p>";
    exit;
}

$content = file_get_contents($contentPath);
$navItems = file_get_contents(__DIR__ . '/../templates/nav_items.html');

// Активные пункты меню
$navItems = str_replace('{HOME_ACTIVE}', $page === 'home' ? 'active' : '', $navItems);
$navItems = str_replace('{PROJECTS_ACTIVE}', $page === 'projects' ? 'active' : '', $navItems);
$navItems = str_replace('{IDEAS_ACTIVE}', $page === 'ideas' ? 'active' : '', $navItems);
$navItems = str_replace('{RESOURCES_ACTIVE}', $page === 'resources' ? 'active' : '', $navItems);
$navItems = str_replace('{EVENTS_ACTIVE}', $page === 'events' ? 'active' : '', $navItems);
$navItems = str_replace('{SERVICES_ACTIVE}', $page === 'services' ? 'active' : '', $navItems);
$navItems = str_replace('{ACTORS_ACTIVE}', $page === 'actors' ? 'active' : '', $navItems);
$navItems = str_replace('{CLUBS_ACTIVE}', $page === 'clubs' ? 'active' : '', $navItems);
$navItems = str_replace('{TOPICS_ACTIVE}', $page === 'topics' ? 'active' : '', $navItems);

$titleMap = [
    'home' => 'Главная',
    'enter-reg' => 'Вход и регистрация',
    'agreement' => 'Пользовательское соглашение',
    'projects' => 'Проекты',
    'how-it-works' => 'Как это работает',
    'news' => 'Новости',
    'ideas' => 'Идеи',
    'resources' => 'Ресурсы',
    'events' => 'События',
    'services' => 'Услуги',
    'actors' => 'Участники',
    'clubs' => 'Клубы',
    'topics' => 'Темы',
    'project-main' => 'Создание проекта'
];

$title = $titleMap[$page] ?? ucfirst($page);
$baseTemplate = file_get_contents(__DIR__ . '/../templates/base.html');

$html = str_replace('{TITLE}', $title, $baseTemplate);
$html = str_replace('{NAV_ITEMS}', $navItems, $html);
$html = str_replace('{CONTENT}', $content, $html);

echo $html;