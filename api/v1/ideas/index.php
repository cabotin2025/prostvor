<?php
// api/v1/ideas/index.php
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
    
    $headers = getallheaders();
    $token = null;
    $current_user_id = null;
    
    if (isset($headers['Authorization'])) {
        if (preg_match('/Bearer\s+(\S+)/', $headers['Authorization'], $matches)) {
            $token = $matches[1];
            try {
                $decoded = JWT::decode($token);
                $current_user_id = $decoded->user_id;
            } catch (Exception $e) {}
        }
    }
    
    if ($method === 'GET') {
        $limit = isset($_GET['limit']) ? (int)$_GET['limit'] : 50;
        $offset = isset($_GET['offset']) ? (int)$_GET['offset'] : 0;
        $search = $_GET['search'] ?? '';
        $direction = $_GET['direction'] ?? '';
        $year = isset($_GET['year']) ? (int)$_GET['year'] : 0;
        $month = isset($_GET['month']) ? (int)$_GET['month'] : 0;
        $day = isset($_GET['day']) ? (int)$_GET['day'] : 0;
        $keyword = $_GET['keyword'] ?? '';
        
        $sql = "
            SELECT 
                i.id,
                i.idea_uuid,
                i.title,
                i.open_part,
                i.closed_part,
                i.commercial_type_id,
                ct.type as commercial_type,
                i.public_type_id,
                pt.type as public_type,
                i.keywords,
                i.created_at,
                a.id as author_id,
                a.nickname as author_nickname,
                a.actor_type_id as author_type,
                a.color_frame as author_color,
                acs.status_id as author_status_id,
                ast.status as author_status_name,
                d.id as direction_id,
                d.name as direction_name
            FROM ideas i
            LEFT JOIN commercial_types ct ON i.commercial_type_id = ct.id
            LEFT JOIN public_types pt ON i.public_type_id = pt.id
            LEFT JOIN actors a ON i.author_id = a.id
            LEFT JOIN actor_current_statuses acs ON a.id = acs.actor_id
            LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
            LEFT JOIN entity_links el ON el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'idea')
                AND el.source_entity_id = i.id
                AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'direction')
                AND el.deleted_at IS NULL
            LEFT JOIN directions d ON el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'direction')
                AND el.target_entity_id = d.id
            WHERE i.deleted_at IS NULL
        ";
        
        $params = [];
        
        if (!empty($search)) {
            $sql .= " AND i.title ILIKE :search";
            $params[':search'] = '%' . $search . '%';
        }
        
        if (!empty($direction)) {
            $sql .= " AND d.name ILIKE :direction";
            $params[':direction'] = '%' . $direction . '%';
        }
        
        if ($year > 0) {
            $sql .= " AND EXTRACT(YEAR FROM i.created_at) = :year";
            $params[':year'] = $year;
        }
        
        if ($month > 0) {
            $sql .= " AND EXTRACT(MONTH FROM i.created_at) = :month";
            $params[':month'] = $month;
        }
        
        if ($day > 0) {
            $sql .= " AND EXTRACT(DAY FROM i.created_at) = :day";
            $params[':day'] = $day;
        }
        
        if (!empty($keyword)) {
            $sql .= " AND EXISTS (SELECT 1 FROM unnest(i.keywords) as kw WHERE kw ILIKE :keyword)";
            $params[':keyword'] = '%' . $keyword . '%';
        }
        
        $sql .= " GROUP BY i.id, ct.type, pt.type, a.id, acs.status_id, ast.status, d.id
                  ORDER BY i.created_at DESC LIMIT :limit OFFSET :offset";
        $params[':limit'] = $limit;
        $params[':offset'] = $offset;
        
        $stmt = $pdo->prepare($sql);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
        }
        $stmt->execute();
        $ideas = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        // Получаем все доступные ключевые слова
        $keywordsStmt = $pdo->query("
            SELECT DISTINCT unnest(keywords) as keyword
            FROM ideas
            WHERE deleted_at IS NULL AND keywords IS NOT NULL AND array_length(keywords, 1) > 0
            ORDER BY keyword
            LIMIT 50
        ");
        $allKeywords = $keywordsStmt->fetchAll(PDO::FETCH_COLUMN);
        
        // Получаем общее количество
        $countSql = "SELECT COUNT(*) FROM ideas WHERE deleted_at IS NULL";
        $countStmt = $pdo->query($countSql);
        $total = $countStmt->fetchColumn();
        
        echo json_encode([
            'success' => true,
            'data' => $ideas,
            'keywords' => $allKeywords,
            'total' => (int)$total,
            'limit' => $limit,
            'offset' => $offset
        ], JSON_UNESCAPED_UNICODE);
        
    } elseif ($method === 'POST' && $current_user_id) {
        $input = json_decode(file_get_contents('php://input'), true);
        
        $title = trim($input['title'] ?? '');
        $open_part = trim($input['open_part'] ?? '');
        $closed_part = trim($input['closed_part'] ?? '');
        $detail_description = trim($input['detail_description'] ?? '');
        $commercial_type_id = isset($input['commercial_type_id']) ? (int)$input['commercial_type_id'] : 2;
        $public_type_id = isset($input['public_type_id']) ? (int)$input['public_type_id'] : 1;
        $keywords = $input['keywords'] ?? [];
        $direction_ids = $input['direction_ids'] ?? [];
        
        if (empty($title)) {
            echo json_encode(['success' => false, 'message' => 'Название идеи обязательно']);
            exit();
        }
        
        if (empty($open_part)) {
            echo json_encode(['success' => false, 'message' => 'Краткое описание обязательно']);
            exit();
        }
        
        $pdo->beginTransaction();
        
        try {
            // Создаем идею
            $stmt = $pdo->prepare("
                INSERT INTO ideas (
                    title, open_part, closed_part, detail_description,
                    commercial_type_id, public_type_id, keywords,
                    author_id, created_by, updated_by
                ) VALUES (
                    :title, :open_part, :closed_part, :detail_description,
                    :commercial_type_id, :public_type_id, :keywords,
                    :author_id, :created_by, :created_by
                ) RETURNING id, idea_uuid
            ");
            
            $stmt->execute([
                ':title' => $title,
                ':open_part' => $open_part,
                ':closed_part' => $closed_part,
                ':detail_description' => $detail_description,
                ':commercial_type_id' => $commercial_type_id,
                ':public_type_id' => $public_type_id,
                ':keywords' => '{' . implode(',', $keywords) . '}',
                ':author_id' => $current_user_id,
                ':created_by' => $current_user_id
            ]);
            
            $result = $stmt->fetch(PDO::FETCH_ASSOC);
            $idea_id = $result['id'];
            
            // Связываем с направлениями
            if (!empty($direction_ids)) {
                $linkTypeId = $pdo->query("SELECT id FROM link_types WHERE code = 'direction'")->fetchColumn();
                $ideaEntityTypeId = $pdo->query("SELECT id FROM entity_types WHERE code = 'idea'")->fetchColumn();
                $directionEntityTypeId = $pdo->query("SELECT id FROM entity_types WHERE code = 'direction'")->fetchColumn();
                
                foreach ($direction_ids as $dir_id) {
                    $stmt = $pdo->prepare("
                        INSERT INTO entity_links (
                            link_type_id,
                            source_entity_type_id, source_entity_id,
                            target_entity_type_id, target_entity_id,
                            created_by
                        ) VALUES (
                            :link_type_id,
                            :source_type_id, :source_id,
                            :target_type_id, :target_id,
                            :created_by
                        )
                    ");
                    $stmt->execute([
                        ':link_type_id' => $linkTypeId,
                        ':source_type_id' => $ideaEntityTypeId,
                        ':source_id' => $idea_id,
                        ':target_type_id' => $directionEntityTypeId,
                        ':target_id' => $dir_id,
                        ':created_by' => $current_user_id
                    ]);
                }
            }
            
            $pdo->commit();
            
            echo json_encode([
                'success' => true,
                'message' => 'Идея успешно создана',
                'data' => [
                    'id' => $idea_id,
                    'idea_uuid' => $result['idea_uuid']
                ]
            ], JSON_UNESCAPED_UNICODE);
            
        } catch (Exception $e) {
            $pdo->rollBack();
            throw $e;
        }
        
    } else {
        http_response_code(405);
        echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    }
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}