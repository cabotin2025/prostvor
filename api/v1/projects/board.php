<?php
// api/v1/projects/board.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');

try {
    $projectId = (int)($_GET['project_id'] ?? 0);
    $pdo = getPDOConnection();

    // 1) Участники проекта
    $pStmt = $pdo->prepare("
        SELECT a.id, a.nickname AS name, ap.role, at.code AS actor_type
        FROM actors_projects ap
        JOIN actors a ON ap.actor_id = a.id
        JOIN actor_types at ON a.actor_type_id = at.id
        WHERE ap.project_id = :id AND ap.is_active = TRUE AND a.deleted_at IS NULL
        ORDER BY ap.joined_at
    ");
    $pStmt->execute([':id' => $projectId]);
    $participants = $pStmt->fetchAll(PDO::FETCH_ASSOC);

    // 2) Группы проекта
    $gStmt = $pdo->prepare("
        SELECT g.id, g.name, g.description, gt.type AS group_type
        FROM groups g
        LEFT JOIN group_types gt ON g.group_type_id = gt.id
        WHERE g.project_id = :id AND g.deleted_at IS NULL
    ");
    $gStmt->execute([':id' => $projectId]);
    $groups = $gStmt->fetchAll(PDO::FETCH_ASSOC);

    // 3) Задачи — из entity_content (content_type = 'note', metadata.type = 'task')
    $tStmt = $pdo->prepare("
        SELECT ec.id, ec.content_text AS title, ec.metadata, ec.created_at
        FROM entity_content ec
        JOIN entity_links el ON ec.entity_link_id = el.id
        WHERE el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
          AND el.source_entity_id = :id
          AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'note')
          AND ec.content_type = 'note'
          AND ec.metadata->>'type' = 'task'
          AND ec.deleted_at IS NULL
        ORDER BY ec.created_at DESC
    ");
    $tStmt->execute([':id' => $projectId]);
    $tasksRaw = $tStmt->fetchAll(PDO::FETCH_ASSOC);

    $tasks = ['planned' => [], 'in_progress' => [], 'paused' => [], 'done' => []];
    foreach ($tasksRaw as $t) {
        $meta = is_array($t['metadata']) ? $t['metadata'] : json_decode($t['metadata'], true);
        $st = $meta['status'] ?? 'planned';
        if (!isset($tasks[$st])) $tasks[$st] = [];
        $tasks[$st][] = [
            'id' => (int)$t['id'],
            'title' => $t['title'],
            'time' => $meta['time'] ?? null,
            'rent' => $meta['rent'] ?? null
        ];
    }

    // 4) Материальные ресурсы проекта — из needs (matresource)
    $rStmt = $pdo->prepare("
        SELECT mrt.category, mrt.sub_category, n.description AS name, n.quantity, n.unit
        FROM needs n
        LEFT JOIN matresource_types mrt ON n.matresource_type_id = mrt.id
        WHERE n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project')
          AND n.owner_id = :id
          AND n.need_type_id = (SELECT id FROM need_types WHERE code = 'matresource')
          AND n.deleted_at IS NULL
    ");
    $rStmt->execute([':id' => $projectId]);
    $materials = $rStmt->fetchAll(PDO::FETCH_ASSOC);

    // 5) Локации проекта — из needs (venue)
    $vStmt = $pdo->prepare("
        SELECT n.description AS name, n.quantity, n.unit
        FROM needs n
        WHERE n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project')
          AND n.owner_id = :id
          AND n.need_type_id = (SELECT id FROM need_types WHERE code = 'venue')
          AND n.deleted_at IS NULL
    ");
    $vStmt->execute([':id' => $projectId]);
    $locations = $vStmt->fetchAll(PDO::FETCH_ASSOC);

    // 6) Финансы — кампания + донатеры
    $fStmt = $pdo->prepare("
        SELECT fc.target_amount, fc.collected_amount, fc.donor_count
        FROM fundraising_campaigns fc
        JOIN entity_links el ON fc.owner_link_id = el.id
        WHERE el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
          AND el.target_entity_id = :id
          AND fc.status = 'active'
        LIMIT 1
    ");
    $fStmt->execute([':id' => $projectId]);
    $finance = $fStmt->fetch(PDO::FETCH_ASSOC) ?: ['target_amount'=>0,'collected_amount'=>0,'donor_count'=>0];

    echo json_encode([
        'success' => true,
        'participants' => $participants,
        'groups' => $groups,
        'tasks' => $tasks,
        'materials' => $materials,
        'locations' => $locations,
        'finance' => $finance
    ], JSON_UNESCAPED_UNICODE);

} catch (Exception $e) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => $e->getMessage()]);
}