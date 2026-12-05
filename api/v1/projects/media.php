<?php
// api/v1/projects/media.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');

try {
    $projectId = (int)($_GET['project_id'] ?? 0);
    $pdo = getPDOConnection();

    $stmt = $pdo->prepare("
        SELECT
            ec.id,
            ec.content_type AS type,
            ec.file_name,
            ec.mime_type,
            ec.file_size,
            ec.metadata->>'category' AS category,
            ec.metadata->>'url' AS url,
            ec.created_at
        FROM entity_content ec
        JOIN entity_links el ON ec.entity_link_id = el.id
        WHERE el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
          AND el.source_entity_id = :id
          AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'attachment')
          AND ec.content_type IN ('image','video','audio','file')
          AND ec.deleted_at IS NULL
        ORDER BY ec.created_at DESC
    ");
    $stmt->execute([':id' => $projectId]);
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

    // Группируем по категории
    $categories = [];
    foreach ($rows as $r) {
        $cat = $r['category'] ?: 'other';
        $categories[$cat][] = [
            'id' => (int)$r['id'],
            'url' => $r['url'] ?: ('/uploads/' . $r['file_name']),
            'type' => $r['type'],
            'mime' => $r['mime_type'],
            'size' => (int)$r['file_size']
        ];
    }

    echo json_encode([
        'success' => true,
        'categories' => $categories
    ], JSON_UNESCAPED_UNICODE);

} catch (Exception $e) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => $e->getMessage()]);
}