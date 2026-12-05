<?php
// api/v1/projects/calendar.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');

try {
    $projectId = (int)($_GET['project_id'] ?? 0);
    $pdo = getPDOConnection();

    // 1) Подсобытия проекта (из sub_events)
    $subStmt = $pdo->prepare("
        SELECT
            se.id,
            'sub_event' AS entry_type,
            se.title,
            se.description,
            se.start_date AS event_date,
            se.start_time,
            se.end_time,
            ses.status AS sub_event_status,
            se.public_type_id,
            NULL AS location
        FROM sub_events se
        LEFT JOIN sub_event_statuses ses ON se.sub_event_status_id = ses.id
        WHERE se.project_id = :id AND se.deleted_at IS NULL
        ORDER BY se.start_date, se.start_time
    ");
    $subStmt->execute([':id' => $projectId]);
    $subEvents = $subStmt->fetchAll(PDO::FETCH_ASSOC);

    // 2) Произвольные записи (calendar_entries через entity_links)
    $customStmt = $pdo->prepare("
        SELECT
            ce.id,
            'custom' AS entry_type,
            ce.title,
            ce.description,
            ce.entry_date AS event_date,
            ce.start_time,
            ce.end_time,
            NULL AS sub_event_status,
            ce.public_type_id,
            ce.location,
            ce.color
        FROM calendar_entries ce
        JOIN entity_links el ON ce.owner_link_id = el.id
        WHERE el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
          AND el.source_entity_id = :id
          AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'owner')
          AND ce.deleted_at IS NULL
        ORDER BY ce.entry_date, ce.start_time
    ");
    $customStmt->execute([':id' => $projectId]);
    $customEntries = $customStmt->fetchAll(PDO::FETCH_ASSOC);

    // Объединяем и сортируем
    $all = array_merge($subEvents, $customEntries);
    usort($all, function ($a, $b) {
        $da = $a['event_date'] . ' ' . ($a['start_time'] ?: '00:00');
        $db = $b['event_date'] . ' ' . ($b['start_time'] ?: '00:00');
        return strcmp($da, $db);
    });

    echo json_encode([
        'success' => true,
        'events' => $all,
        'sub_events_count' => count($subEvents),
        'custom_count' => count($customEntries)
    ], JSON_UNESCAPED_UNICODE);

} catch (Exception $e) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => $e->getMessage()]);
}