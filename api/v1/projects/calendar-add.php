<?php
// api/v1/projects/calendar-add.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');

$body = json_decode(file_get_contents('php://input'), true);
$projectId = (int)($body['project_id'] ?? 0);
$userId = (int)($body['user_id'] ?? 0);
$date = $body['date'] ?? null;
$startTime = $body['start_time'] ?? null;
$endTime = $body['end_time'] ?? null;
$title = trim($body['title'] ?? '');
$description = trim($body['description'] ?? '');

if (!$projectId || !$date || !$title) {
    echo json_encode(['success' => false, 'message' => 'Не хватает полей']);
    exit();
}

$pdo = getPDOConnection();
$pdo->beginTransaction();

try {
    // 1) Создаём или находим entity_link для владельца (project)
    $linkStmt = $pdo->prepare("
        SELECT id FROM entity_links
        WHERE link_type_id = (SELECT id FROM link_types WHERE code = 'owner')
          AND source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
          AND source_entity_id = :pid
          AND target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'actor')
          AND target_entity_id = :uid
          AND deleted_at IS NULL
        LIMIT 1
    ");
    $linkStmt->execute([':pid' => $projectId, ':uid' => $userId]);
    $linkId = $linkStmt->fetchColumn();

    if (!$linkId) {
        $ins = $pdo->prepare("
            INSERT INTO entity_links
            (link_type_id, source_entity_type_id, source_entity_id,
             target_entity_type_id, target_entity_id, created_by, updated_by)
            VALUES (
                (SELECT id FROM link_types WHERE code = 'owner'),
                (SELECT id FROM entity_types WHERE code = 'project'), :pid,
                (SELECT id FROM entity_types WHERE code = 'actor'), :uid,
                :cb, :ub
            ) RETURNING id
        ");
        $ins->execute([':pid' => $projectId, ':uid' => $userId, ':cb' => $userId, ':ub' => $userId]);
        $linkId = $ins->fetchColumn();
    }

    // 2) Создаём запись календаря
    $stmt = $pdo->prepare("
        INSERT INTO calendar_entries
        (owner_link_id, title, description, entry_date, start_time, end_time,
         is_all_day, public_type_id, created_by_actor_id)
        VALUES (:link, :t, :d, :ed, :st, :et, FALSE,
                (SELECT id FROM public_types WHERE type = 'public'), :uid)
        RETURNING id, entry_uuid
    ");
    $stmt->execute([
        ':link' => $linkId,
        ':t' => $title,
        ':d' => $description,
        ':ed' => $date,
        ':st' => $startTime ?: null,
        ':et' => $endTime ?: null,
        ':uid' => $userId
    ]);
    $row = $stmt->fetch(PDO::FETCH_ASSOC);

    $pdo->commit();
    echo json_encode(['success' => true, 'data' => $row]);

} catch (Exception $e) {
    $pdo->rollBack();
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => $e->getMessage()]);
}