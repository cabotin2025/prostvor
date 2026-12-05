<?php
// api/v1/auth/register.php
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
$nickname = trim($input['nickname'] ?? '');
$email = trim($input['email'] ?? '');
$password = $input['password'] ?? '';
$phone = $input['phone'] ?? '';
$locality = $input['locality'] ?? '';
$type = $input['type'] ?? 'person';
$gender = $input['gender'] ?? '';

if (empty($nickname) || empty($email) || empty($password)) {
    echo json_encode(['success' => false, 'message' => 'Заполните все обязательные поля']);
    exit();
}

if (strlen($password) < 6) {
    echo json_encode(['success' => false, 'message' => 'Пароль должен быть не менее 6 символов']);
    exit();
}

try {
    $pdo = getPDOConnection();
    
    // Проверяем, не существует ли пользователь с таким nickname
    $stmt = $pdo->prepare("SELECT COUNT(*) FROM actors WHERE nickname = :nickname AND deleted_at IS NULL");
    $stmt->execute([':nickname' => $nickname]);
    if ($stmt->fetchColumn() > 0) {
        echo json_encode(['success' => false, 'message' => 'Пользователь с таким nickname уже существует']);
        exit();
    }
    
    // Определяем actor_type_id
    // 4 - физическое лицо (person), 5 - сообщество (community), 6 - организация (organization)
    $actor_type_id = 4; // По умолчанию физическое лицо
    if ($type === 'organization') {
        $actor_type_id = 6;
    } elseif ($type === 'community') {
        $actor_type_id = 5;
    }
    
    // Получаем максимальный ID для новой записи
    $stmt = $pdo->query("SELECT COALESCE(MAX(id), 0) + 1 FROM actors");
    $new_id = $stmt->fetchColumn();
    
    // Создаем актора
    $stmt = $pdo->prepare("
        INSERT INTO actors (
            id,
            nickname, 
            actor_type_id,
            color_frame,
            is_active,
            created_by,
            updated_by,
            created_at,
            updated_at
        ) VALUES (
            :id,
            :nickname, 
            :actor_type_id,
            '#A8E40A',
            true,
            1,
            1,
            NOW(),
            NOW()
        )
    ");
    $stmt->execute([
        ':id' => $new_id,
        ':nickname' => $nickname,
        ':actor_type_id' => $actor_type_id
    ]);
    $actor_id = $new_id;
    
    // Пробуем сохранить email и телефон (если есть таблица actor_details)
    try {
        // Проверяем существование таблицы actor_details
        $stmt = $pdo->query("SELECT to_regclass('public.actor_details')");
        $tableExists = $stmt->fetchColumn();
        
        if ($tableExists) {
            $stmt = $pdo->prepare("
                INSERT INTO actor_details (actor_id, email, phone, first_name, gender)
                VALUES (:actor_id, :email, :phone, :name, :gender)
                ON CONFLICT (actor_id) DO UPDATE 
                SET email = EXCLUDED.email, phone = EXCLUDED.phone, 
                    first_name = EXCLUDED.first_name, gender = EXCLUDED.gender
            ");
            $stmt->execute([
                ':actor_id' => $actor_id,
                ':email' => $email,
                ':phone' => $phone,
                ':name' => $nickname,
                ':gender' => $gender
            ]);
        }
    } catch (Exception $e) {
        error_log("actor_details not available: " . $e->getMessage());
    }
    
    // Пробуем установить статус (если есть таблица actor_current_statuses)
    try {
        $stmt = $pdo->query("SELECT to_regclass('public.actor_current_statuses')");
        $tableExists = $stmt->fetchColumn();
        
        if ($tableExists) {
            $stmt = $pdo->prepare("
                INSERT INTO actor_current_statuses (actor_id, status_id)
                VALUES (:actor_id, 7)
                ON CONFLICT (actor_id) DO NOTHING
            ");
            $stmt->execute([':actor_id' => $actor_id]);
        }
    } catch (Exception $e) {
        error_log("actor_current_statuses not available: " . $e->getMessage());
    }
    
    // Генерируем JWT токен
    $token = JWT::encode([
        'user_id' => $actor_id,
        'nickname' => $nickname,
        'email' => $email,
        'exp' => time() + (7 * 24 * 60 * 60)
    ]);
    
    $response = [
        'success' => true,
        'message' => 'Регистрация успешна',
        'token' => $token,
        'user' => [
            'actor_id' => (int)$actor_id,
            'nickname' => $nickname,
            'email' => $email,
            'phone' => $phone,
            'locality' => $locality,
            'type' => $type,
            'gender' => $gender,
            'global_status' => 'Участник ТЦ',
            'status_id' => 7,
            'actor_type_id' => $actor_type_id,
            'color_frame' => '#A8E40A'
        ]
    ];
    
    echo json_encode($response, JSON_UNESCAPED_UNICODE);
    
} catch (Exception $e) {
    error_log("Register error: " . $e->getMessage());
    echo json_encode([
        'success' => false,
        'message' => 'Ошибка сервера: ' . $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}