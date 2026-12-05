<?php
// api/v1/ideas/comments.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';
require_once __DIR__ . '/../../../config/jwt.php';

header('Content-Type: application/json');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

try {
    $pdo = getPDOConnection();
    $method = $_SERVER['REQUEST_METHOD'];
    $idea_id = isset($_GET['id']) ? (int)$_GET['id'] : 0;
    
    // Получаем токен
    $token = null;
    $current_user_id = null;
    $user_nickname = null;
    
    $headers = getallheaders();
    if (isset($headers['Authorization'])) {
        if (preg_match('/Bearer\s+(\S+)/', $headers['Authorization'], $matches)) {
            $token = $matches[1];
        }
    }
    
    if (!$token && isset($_SERVER['HTTP_AUTHORIZATION'])) {
        if (preg_match('/Bearer\s+(\S+)/', $_SERVER['HTTP_AUTHORIZATION'], $matches)) {
            $token = $matches[1];
        }
    }
    
    if ($token) {
        try {
            $decoded = JWT::decode($token);
            $current_user_id = $decoded->user_id;
            $user_nickname = $decoded->nickname ?? 'user_' . $current_user_id;
            
            // Проверяем, существует ли пользователь в БД
            $stmt = $pdo->prepare("SELECT id FROM actors WHERE id = :user_id");
            $stmt->execute([':user_id' => $current_user_id]);
            $userExists = $stmt->fetchColumn();
            
            // Если пользователь не существует, создаем его
            if (!$userExists) {
                $stmt = $pdo->prepare("
                    INSERT INTO actors (id, nickname, actor_type_id, color_frame, created_by, updated_by)
                    VALUES (:id, :nickname, 4, '#A8E40A', 1, 1)
                ");
                $stmt->execute([
                    ':id' => $current_user_id,
                    ':nickname' => $user_nickname
                ]);
                echo "<!-- Created user ID: $current_user_id -->\n";
            }
        } catch (Exception $e) {
            error_log("JWT decode error: " . $e->getMessage());
        }
    }
    
    // Если нет пользователя, используем ID=1
    if (!$current_user_id) {
        $current_user_id = 1;
    }
    
    if ($method === 'GET') {
        $limit = isset($_GET['limit']) ? (int)$_GET['limit'] : 50;
        $offset = isset($_GET['offset']) ? (int)$_GET['offset'] : 0;
        
        // Получаем комментарии
        $stmt = $pdo->prepare("
            SELECT 
                ec.id as comment_id,
                ec.content_uuid,
                ec.content_text as comment_text,
                ec.created_at as comment_date,
                ec.created_by as author_id,
                a.nickname as author_nickname,
                a.actor_type_id as author_type,
                a.color_frame as author_color,
                acs.status_id as author_status_id,
                ast.status as author_status_name
            FROM entity_content ec
            JOIN entity_links el ON ec.entity_link_id = el.id
            JOIN actors a ON ec.created_by = a.id
            LEFT JOIN actor_current_statuses acs ON a.id = acs.actor_id
            LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
            WHERE el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'idea')
              AND el.source_entity_id = :idea_id
              AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'comment')
              AND el.deleted_at IS NULL
              AND ec.deleted_at IS NULL
            ORDER BY ec.created_at DESC
            LIMIT :limit OFFSET :offset
        ");
        $stmt->bindValue(':idea_id', $idea_id, PDO::PARAM_INT);
        $stmt->bindValue(':limit', $limit, PDO::PARAM_INT);
        $stmt->bindValue(':offset', $offset, PDO::PARAM_INT);
        $stmt->execute();
        $comments = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        echo json_encode([
            'success' => true,
            'data' => $comments,
            'total' => count($comments)
        ], JSON_UNESCAPED_UNICODE);
        
    } elseif ($method === 'POST') {
        if (!$idea_id) {
            echo json_encode(['success' => false, 'message' => 'ID идеи не указан']);
            exit();
        }
        
        $input = json_decode(file_get_contents('php://input'), true);
        $comment_text = trim($input['comment'] ?? '');
        
        if (empty($comment_text)) {
            echo json_encode(['success' => false, 'message' => 'Комментарий не может быть пустым']);
            exit();
        }
        
        $pdo->beginTransaction();
        
        try {
            // Получаем ID типов
            $stmt = $pdo->query("SELECT id FROM entity_types WHERE code = 'idea'");
            $ideaEntityTypeId = $stmt->fetchColumn();
            
            $stmt = $pdo->query("SELECT id FROM entity_types WHERE code = 'comment'");
            $commentEntityTypeId = $stmt->fetchColumn();
            
            if (!$commentEntityTypeId) {
                $stmt = $pdo->prepare("
                    INSERT INTO entity_types (code, table_name, description) 
                    VALUES ('comment', 'entity_content', 'Комментарии к сущностям')
                    ON CONFLICT (code) DO NOTHING
                    RETURNING id
                ");
                $stmt->execute();
                $commentEntityTypeId = $stmt->fetchColumn();
            }
            
            $stmt = $pdo->query("SELECT id FROM link_types WHERE code = 'comment'");
            $commentLinkTypeId = $stmt->fetchColumn();
            
            if (!$commentLinkTypeId) {
                $stmt = $pdo->prepare("
                    INSERT INTO link_types (code, name_ru, name_en, description, allows_content) 
                    VALUES ('comment', 'Комментарий', 'Comment', 'Комментарии к сущностям', TRUE)
                    ON CONFLICT (code) DO NOTHING
                    RETURNING id
                ");
                $stmt->execute();
                $commentLinkTypeId = $stmt->fetchColumn();
            }
            
            // Создаем связь
            $stmt = $pdo->prepare("
                INSERT INTO entity_links (
                    link_type_id,
                    source_entity_type_id,
                    source_entity_id,
                    target_entity_type_id,
                    target_entity_id,
                    created_by
                ) VALUES (
                    :link_type_id,
                    :source_type_id,
                    :source_id,
                    :target_type_id,
                    :target_id,
                    :created_by
                ) RETURNING id
            ");
            
            $stmt->execute([
                ':link_type_id' => $commentLinkTypeId,
                ':source_type_id' => $ideaEntityTypeId,
                ':source_id' => $idea_id,
                ':target_type_id' => $commentEntityTypeId,
                ':target_id' => 0,
                ':created_by' => $current_user_id
            ]);
            $link_id = $stmt->fetchColumn();
            
            // Создаем контент комментария
            $stmt = $pdo->prepare("
                INSERT INTO entity_content (
                    entity_link_id,
                    content_type,
                    content_text,
                    created_by
                ) VALUES (
                    :link_id,
                    'comment',
                    :content_text,
                    :created_by
                ) RETURNING id
            ");
            $stmt->execute([
                ':link_id' => $link_id,
                ':content_text' => $comment_text,
                ':created_by' => $current_user_id
            ]);
            $content_id = $stmt->fetchColumn();
            
            // Обновляем target_entity_id
            $stmt = $pdo->prepare("
                UPDATE entity_links 
                SET target_entity_id = :content_id
                WHERE id = :link_id
            ");
            $stmt->execute([
                ':content_id' => $content_id,
                ':link_id' => $link_id
            ]);
            
            $pdo->commit();
            
            echo json_encode([
                'success' => true,
                'message' => 'Комментарий добавлен',
                'data' => [
                    'link_id' => $link_id,
                    'content_id' => $content_id
                ]
            ], JSON_UNESCAPED_UNICODE);
            
        } catch (Exception $e) {
            $pdo->rollBack();
            error_log("Error saving comment: " . $e->getMessage());
            echo json_encode([
                'success' => false,
                'message' => 'Ошибка при добавлении комментария: ' . $e->getMessage()
            ], JSON_UNESCAPED_UNICODE);
        }
        
    } else {
        http_response_code(405);
        echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    }
    
} catch (Exception $e) {
    error_log("Fatal error in comments.php: " . $e->getMessage());
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'message' => 'Внутренняя ошибка сервера: ' . $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}