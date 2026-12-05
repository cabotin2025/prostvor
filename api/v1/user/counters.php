<?php
// api/v1/user/counters.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/jwt.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

try {
    // Получаем токен
    $headers = getallheaders();
    $token = null;
    
    if (isset($headers['Authorization'])) {
        if (preg_match('/Bearer\s+(\S+)/', $headers['Authorization'], $matches)) {
            $token = $matches[1];
        }
    }
    
    if (!$token) {
        echo json_encode(['success' => false, 'message' => 'Требуется авторизация']);
        exit();
    }
    
    // Декодируем токен
    $decoded = JWT::decode($token);
    $actor_id = $decoded->user_id;
    
    $pdo = getPDOConnection();
    
    // Избранное
    $stmt = $pdo->prepare("
        SELECT COUNT(*) as count 
        FROM favorites 
        WHERE actor_id = :actor_id AND deleted_at IS NULL
    ");
    $stmt->execute([':actor_id' => $actor_id]);
    $favorites = $stmt->fetch(PDO::FETCH_ASSOC)['count'] ?? 0;
    
    // Заметки
    $stmt = $pdo->prepare("
        SELECT COUNT(*) as count 
        FROM notes 
        WHERE actor_id = :actor_id AND deleted_at IS NULL
    ");
    $stmt->execute([':actor_id' => $actor_id]);
    $notes = $stmt->fetch(PDO::FETCH_ASSOC)['count'] ?? 0;
    
    // Закладки (bookmarks)
    $stmt = $pdo->prepare("
        SELECT COUNT(*) as count 
        FROM bookmarks 
        WHERE actor_id = :actor_id AND deleted_at IS NULL
    ");
    $stmt->execute([':actor_id' => $actor_id]);
    $bookmarks = $stmt->fetch(PDO::FETCH_ASSOC)['count'] ?? 0;
    
    echo json_encode([
        'success' => true,
        'favorites' => (int)$favorites,
        'notes' => (int)$notes,
        'bookmarks' => (int)$bookmarks
    ]);
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ]);
}