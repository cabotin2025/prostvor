<?php
// api/v1/projects/verify.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');

$body = json_decode(file_get_contents('php://input'), true);
$projectId = (int)($body['project_id'] ?? 0);
$role      = trim($body['role'] ?? '');
$checked   = !empty($body['checked']);
$userId    = (int)($body['user_id'] ?? 0);

$allowed = ['platform','project_tutor','direction_tutor','tc_head'];
if (!in_array($role, $allowed) || !$projectId || !$userId) {
    echo json_encode(['success' => false, 'message' => 'Неверные параметры']);
    exit();
}

$pdo = getPDOConnection();

$check = $pdo->prepare("
    SELECT el.id FROM entity_links el
    WHERE el.link_type_id = (SELECT id FROM link_types WHERE code = 'verification')
      AND el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
      AND el.target_entity_id = :pid
      AND el.metadata->>'verification_type' = :role
      AND el.deleted_at IS NULL
    LIMIT 1
");
$check->execute([':pid' => $projectId, ':role' => $role]);
$existing = $check->fetchColumn();

$metadata = json_encode([
    'verification_type' => $role,
    'verified' => $checked,
    'user_id' => $userId,
    'timestamp' => date('c')
], JSON_UNESCAPED_UNICODE);

if ($existing) {
    $pdo->prepare("UPDATE entity_links SET metadata = :m, updated_at = NOW() WHERE id = :id")
        ->execute([':m' => $metadata, ':id' => $existing]);
} else {
    $pdo->prepare("
        INSERT INTO entity_links
        (link_type_id, source_entity_type_id, source_entity_id,
         target_entity_type_id, target_entity_id, metadata, created_by, updated_by)
        VALUES (
            (SELECT id FROM link_types WHERE code = 'verification'),
            (SELECT id FROM entity_types WHERE code = 'actor'), :uid,
            (SELECT id FROM entity_types WHERE code = 'project'), :pid,
            :m, :uid, :uid
        )
    ")->execute([':uid' => $userId, ':pid' => $projectId, ':m' => $metadata]);
}

echo json_encode(['success' => true]);