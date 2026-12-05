<?php
// api/v1/projects/media-delete.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');

$body = json_decode(file_get_contents('php://input'), true);
$contentId = (int)($body['id'] ?? 0);
$userId    = (int)($body['user_id'] ?? 0);

if (!$contentId) { echo json_encode(['success'=>false]); exit(); }

$pdo = getPDOConnection();

// Находим файл
$s = $pdo->prepare("SELECT file_name, metadata FROM entity_content WHERE id = :id");
$s->execute([':id' => $contentId]);
$row = $s->fetch(PDO::FETCH_ASSOC);

if ($row) {
    $meta = is_array($row['metadata']) ? $row['metadata'] : json_decode($row['metadata'], true);
    $url = $meta['url'] ?? null;
    if ($url) {
        $path = __DIR__ . '/../../..' . $url;
        if (file_exists($path)) unlink($path);
    }

    // Мягкое удаление
    $pdo->prepare("
        UPDATE entity_content
        SET deleted_at = NOW(), updated_by = :u
        WHERE id = :id
    ")->execute([':u' => $userId, ':id' => $contentId]);
}

echo json_encode(['success' => true]);