<?php
// api/v1/projects/update-status.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') { http_response_code(200); exit(); }

try {
    $body = json_decode(file_get_contents('php://input'), true);
    $projectId = (int)($body['project_id'] ?? 0);
    $status = trim($body['status'] ?? '');
    $userId = (int)($body['user_id'] ?? 0);

    $allowed = ['initiation','formation','verification','in_progres','paused','completed','deleted'];
    if (!in_array($status, $allowed)) {
        echo json_encode(['success'=>false,'message'=>'Недопустимый статус']);
        exit();
    }

    $pdo = getPDOConnection();

    // Особое правило: initBtn в статусе completed → создаём копию
    if ($status === 'initiation') {
        $cur = $pdo->prepare("
            SELECT p.*, ps.status AS current_status
            FROM projects p
            JOIN project_statuses ps ON p.project_status_id = ps.id
            WHERE p.id = :id AND p.deleted_at IS NULL
        ");
        $cur->execute([':id' => $projectId]);
        $old = $cur->fetch(PDO::FETCH_ASSOC);

        if ($old && $old['current_status'] === 'completed') {
            // Формируем уникальное название копии
            $base = $old['full_title'] ?: $old['title'];
            $newTitle = $base . ' (копия)';
            $i = 1;
            $check = $pdo->prepare("SELECT COUNT(*) FROM projects WHERE full_title = :t");
            while (true) {
                $check->execute([':t' => $newTitle]);
                if (!$check->fetchColumn()) break;
                $i++;
                $newTitle = $base . " (копия $i)";
            }

            $ins = $pdo->prepare("
                INSERT INTO projects
                (title, full_title, description, commercial_type_id, public_type_id,
                 direction_id, locality_id, author_id, director_id,
                 project_status_id, start_date, end_date, start_time, end_time,
                 keywords, created_by, updated_by)
                VALUES (:title, :full_title, :description, :ct, :pt, :dir, :loc,
                        :author, :director,
                        (SELECT id FROM project_statuses WHERE status = 'initiation'),
                        :sd, :ed, :st, :et, :kw, :cb, :ub)
                RETURNING id
            ");
            $ins->execute([
                ':title' => $old['title'],
                ':full_title' => $newTitle,
                ':description' => $old['description'],
                ':ct' => $old['commercial_type_id'],
                ':pt' => $old['public_type_id'],
                ':dir' => $old['direction_id'],
                ':loc' => $old['locality_id'],
                ':author' => $userId ?: $old['author_id'],
                ':director' => $userId ?: $old['director_id'],
                ':sd' => $old['start_date'],
                ':ed' => $old['end_date'],
                ':st' => $old['start_time'],
                ':et' => $old['end_time'],
                ':kw' => $old['keywords'],
                ':cb' => $userId ?: $old['created_by'],
                ':ub' => $userId ?: $old['updated_by']
            ]);
            $newId = $ins->fetchColumn();

            echo json_encode([
                'success' => true,
                'action' => 'created_copy',
                'data' => ['id' => $newId, 'full_title' => $newTitle]
            ], JSON_UNESCAPED_UNICODE);
            exit();
        }
    }

    // Обычное изменение статуса
    $stmt = $pdo->prepare("
        UPDATE projects
        SET project_status_id = (SELECT id FROM project_statuses WHERE status = :s),
            updated_at = NOW(),
            updated_by = COALESCE(:u, updated_by)
        WHERE id = :id AND deleted_at IS NULL
    ");
    $stmt->execute([':s'=>$status, ':u'=>$userId ?: null, ':id'=>$projectId]);

    echo json_encode(['success'=>true, 'action'=>'status_updated', 'status'=>$status]);

} catch (Exception $e) {
    http_response_code(400);
    echo json_encode(['success'=>false, 'message'=>$e->getMessage()]);
}