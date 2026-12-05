<?php
// api/v1/index.php - Главный роутер API v1
require_once '../../config/cors.php';
require_once '../../config/app.php';

// Разбираем путь
$path = $_SERVER['PATH_INFO'] ?? '/';
$method = $_SERVER['REQUEST_METHOD'];

// Маршруты
$routes = [
    'GET /health' => 'HealthController@check',
    
    // Auth
    'POST /auth/login' => 'AuthController@login',
    'POST /auth/register' => 'AuthController@register',
    'POST /auth/logout' => 'AuthController@logout',
    'GET /auth/me' => 'AuthController@me',
    'POST /auth/refresh' => 'AuthController@refresh',
    
    // Actors
    'GET /actors' => 'ActorController@index',
    'GET /actors/{id}' => 'ActorController@show',
    'POST /actors' => 'ActorController@create',
    'PUT /actors/{id}' => 'ActorController@update',
    'DELETE /actors/{id}' => 'ActorController@delete',
    'GET /actors/{id}/projects' => 'ActorController@projects',
    'GET /actors/{id}/status' => 'ActorController@status',
    
    // Projects
    'GET /projects' => 'ProjectController@index',
    'GET /projects/{id}' => 'ProjectController@show',
    'POST /projects' => 'ProjectController@create',
    'PUT /projects/{id}' => 'ProjectController@update',
    'DELETE /projects/{id}' => 'ProjectController@delete',
    'GET /projects/{id}/participants' => 'ProjectController@participants',
    'GET /projects/{id}/tasks' => 'ProjectController@tasks',
    'GET /projects/{id}/needs' => 'ProjectController@needs',
    
    // Events
    'GET /events' => 'EventController@index',
    'GET /events/{id}' => 'EventController@show',
    'POST /events' => 'EventController@create',
    
    // Calendar
    'GET /calendar' => 'CalendarController@index',
    'POST /calendar/entries' => 'CalendarController@createEntry',
    'PUT /calendar/entries/{id}' => 'CalendarController@updateEntry',
    'DELETE /calendar/entries/{id}' => 'CalendarController@deleteEntry',
    
    // Topics
    'GET /topics' => 'TopicController@index',
    'GET /topics/{id}' => 'TopicController@show',
    'POST /topics' => 'TopicController@create',
    'GET /topics/{id}/discussions' => 'TopicController@discussions',
    'POST /topics/{id}/bookmark' => 'TopicController@bookmark',
    
    // Communications
    'GET /favorites' => 'FavoriteController@index',
    'POST /favorites' => 'FavoriteController@add',
    'DELETE /favorites' => 'FavoriteController@remove',
    'GET /notes' => 'NoteController@index',
    'POST /notes' => 'NoteController@save',
    'GET /messages' => 'MessageController@index',
    'POST /messages' => 'MessageController@send',
    'GET /ratings' => 'RatingController@index',
    'POST /ratings' => 'RatingController@add',
    
    // Search
    'GET /search' => 'SearchController@search',
    
    // Geo
    'GET /geo/countries' => 'GeoController@countries',
    'GET /geo/regions' => 'GeoController@regions',
    'GET /geo/localities' => 'GeoController@localities',
    'GET /geo/nearby' => 'GeoController@nearby'
];

// Находим подходящий маршрут
$routeKey = "$method $path";
$handler = $routes[$routeKey] ?? null;

if (!$handler) {
    // Пробуем найти маршрут с параметрами
    foreach ($routes as $route => $h) {
        $pattern = preg_replace('/\{[^\}]+\}/', '([^/]+)', $route);
        $pattern = str_replace('/', '\/', $pattern);
        
        if (preg_match("/^$pattern$/", $routeKey, $matches)) {
            $handler = $h;
            array_shift($matches); // Убираем полное совпадение
            $_REQUEST['route_params'] = $matches;
            break;
        }
    }
}

if (!$handler) {
    http_response_code(404);
    echo json_encode(['success' => false, 'message' => 'Route not found']);
    exit;
}

// Загружаем и вызываем контроллер
list($controller, $method) = explode('@', $handler);
require_once __DIR__ . "/../../src/Controllers/{$controller}.php";

$controllerInstance = new $controller();
$controllerInstance->$method();
?>