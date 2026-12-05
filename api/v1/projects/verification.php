<?php
// api/v1/projects/verification.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');

try {
    $projectId = (int)($_GET['project_id'] ?? 0);
    $pdo = getPDOConnection();

    $result = [
        'platform' => false,
        'project_tutor' => false,
        'direction_tutor' => false,
        'tc_head' => false
    ];

    $stmt = $pdo->prepare("
        SELECT el.metadata, el.source_entity_id AS user_id, a.nickname
        FROM entity_links el
        LEFT JOIN actors a ON el.source_entity_id = a.id
        WHERE el.link_type_id = (SELECT id FROM link_types WHERE code = 'verification')
          AND el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
          AND el.target_entity_id = :id
          AND el.deleted_at IS NULL
    ");
    $stmt->execute([':id' => $projectId]);

    foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $row) {
        $meta = is_array($row['metadata']) ? $row['metadata'] : json_decode($row['metadata'], true);
        $type = $meta['verification_type'] ?? null;
        if ($type && array_key_exists($type, $result)) {
            $result[$type] = !empty($meta['verified']);
        }
    }

    echo json_encode(['success' => true, 'verification' => $result], JSON_UNESCAPED_UNICODE);

} catch (Exception $e) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => $e->getMessage()]);
}