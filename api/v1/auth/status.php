<?php
// api/v1/auth/status.php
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
    $headers = getallheaders();
    $token = null;
    
    if (isset($headers['Authorization'])) {
        if (preg_match('/Bearer\s+(\S+)/', $headers['Authorization'], $matches)) {
            $token = $matches[1];
        }
    }
    
    if (!$token) {
        echo json_encode([
            'success' => true,
            'statuses' => ['Гость'],
            'max_level' => 0,
            'actor_id' => null
        ]);
        exit();
    }
    
    $decoded = JWT::decode($token);
    $actor_id = $decoded->user_id;
    
    $pdo = getPDOConnection();
    
    $stmt = $pdo->prepare("
        SELECT 
            s.actor_status_id as id,
            s.status as name,
            s.description
        FROM actor_current_statuses acs
        JOIN actor_statuses s ON acs.actor_status_id = s.actor_status_id
        WHERE acs.actor_id = :actor_id
    ");
    $stmt->execute([':actor_id' => $actor_id]);
    $current_status = $stmt->fetch(PDO::FETCH_ASSOC);
    
    $current_level = $current_status ? $current_status['id'] : 7;
    $stmt = $pdo->prepare("
        SELECT 
            actor_status_id as id,
            status as name,
            description
        FROM actor_statuses 
        WHERE actor_status_id <= :level
        ORDER BY actor_status_id
    ");
    $stmt->execute([':level' => $current_level]);
    $all_statuses = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    echo json_encode([
        'success' => true,
        'data' => $all_statuses,
        'statuses' => array_column($all_statuses, 'name'),
        'current_status' => $current_status,
        'max_level' => $current_level,
        'actor_id' => $actor_id
    ]);
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ]);
}