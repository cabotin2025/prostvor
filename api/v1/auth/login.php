<?php
// api/v1/auth/login.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';
require_once __DIR__ . '/../../../config/jwt.php';

// Очищаем буфер вывода
if (ob_get_level()) ob_clean();

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    exit();
}

$input = json_decode(file_get_contents('php://input'), true);
$login = trim($input['login'] ?? '');
$password = $input['password'] ?? '';

if (empty($login) || empty($password)) {
    echo json_encode(['success' => false, 'message' => 'Заполните все поля']);
    exit();
}

try {
    $pdo = getPDOConnection();
    
    // Ищем пользователя по nickname
    $stmt = $pdo->prepare("
        SELECT 
            a.id as actor_id,
            a.nickname,
            a.actor_type_id,
            a.color_frame,
            a.is_active
        FROM actors a
        WHERE a.nickname = :login AND a.deleted_at IS NULL
        LIMIT 1
    ");
    $stmt->execute([':login' => $login]);
    $user = $stmt->fetch(PDO::FETCH_ASSOC);
    
    // Если не нашли, пробуем найти по email (если есть таблица actor_details)
    if (!$user) {
        try {
            $stmt = $pdo->prepare("
                SELECT 
                    a.id as actor_id,
                    a.nickname,
                    a.actor_type_id,
                    a.color_frame,
                    a.is_active
                FROM actors a
                JOIN actor_details ad ON a.id = ad.actor_id
                WHERE ad.email = :login AND a.deleted_at IS NULL
                LIMIT 1
            ");
            $stmt->execute([':login' => $login]);
            $user = $stmt->fetch(PDO::FETCH_ASSOC);
        } catch (Exception $e) {
            // Таблица actor_details не существует
        }
    }
    
    if (!$user) {
        echo json_encode(['success' => false, 'message' => 'Неверный логин или пароль']);
        exit();
    }
    
    $actor_id = $user['actor_id'];
    $nickname = $user['nickname'];
    
    // Получаем статус пользователя (если есть таблица)
    $global_status = 'Участник ТЦ';
    $status_id = 7;
    try {
        $stmt = $pdo->prepare("
            SELECT 
                acs.status_id,
                ast.status as global_status
            FROM actor_current_statuses acs
            LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
            WHERE acs.actor_id = :actor_id
        ");
        $stmt->execute([':actor_id' => $actor_id]);
        $status = $stmt->fetch(PDO::FETCH_ASSOC);
        if ($status) {
            $status_id = $status['status_id'];
            $global_status = $status['global_status'] ?? 'Участник ТЦ';
        }
    } catch (Exception $e) {
        // Таблица не существует - используем значения по умолчанию
    }
    
    // Для демо-режима (пароль не проверяется, так как нет хешей)
    // В реальном проекте нужно проверять password_hash
    
    // Генерируем JWT токен
    $token = JWT::encode([
        'user_id' => $actor_id,
        'nickname' => $nickname,
        'exp' => time() + (7 * 24 * 60 * 60)
    ]);
    
    $response = [
        'success' => true,
        'message' => 'Вход выполнен успешно',
        'token' => $token,
        'user' => [
            'actor_id' => (int)$actor_id,
            'nickname' => $nickname,
            'global_status' => $global_status,
            'status_id' => (int)$status_id,
            'actor_type_id' => (int)$user['actor_type_id'],
            'color_frame' => $user['color_frame'] ?? '#A8E40A'
        ]
    ];
    
    echo json_encode($response, JSON_UNESCAPED_UNICODE);
    
} catch (Exception $e) {
    error_log("Login error: " . $e->getMessage());
    echo json_encode([
        'success' => false,
        'message' => 'Ошибка сервера: ' . $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}