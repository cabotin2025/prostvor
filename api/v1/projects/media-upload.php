<?php
// api/v1/projects/media-upload.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');

$projectId = (int)($_POST['project_id'] ?? 0);
$category  = trim($_POST['category'] ?? 'other');
$userId    = (int)($_POST['user_id'] ?? 0);

if (!$projectId || empty($_FILES['files'])) {
    echo json_encode(['success' => false, 'message' => 'Не хватает данных']);
    exit();
}

$uploadDir = __DIR__ . "/../../../uploads/projects/$projectId/$category";
if (!is_dir($uploadDir)) mkdir($uploadDir, 0775, true);

$pdo = getPDOConnection();
$pdo->beginTransaction();

try {
    // Получаем/создаём entity_link для проекта (attachment)
    $linkStmt = $pdo->prepare("
        SELECT id FROM entity_links
        WHERE link_type_id = (SELECT id FROM link_types WHERE code = 'attachment')
          AND source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
          AND source_entity_id = :pid
          AND deleted_at IS NULL
        LIMIT 1
    ");
    $linkStmt->execute([':pid' => $projectId]);
    $linkId = $linkStmt->fetchColumn();

    if (!$linkId) {
        $ins = $pdo->prepare("
            INSERT INTO entity_links
            (link_type_id, source_entity_type_id, source_entity_id,
             target_entity_type_id, target_entity_id, created_by, updated_by)
            VALUES (
                (SELECT id FROM link_types WHERE code = 'attachment'),
                (SELECT id FROM entity_types WHERE code = 'project'), :pid,
                (SELECT id FROM entity_types WHERE code = 'project'), :pid,
                :cb, :ub
            ) RETURNING id
        ");
        $ins->execute([':pid' => $projectId, ':cb' => $userId, ':ub' => $userId]);
        $linkId = $ins->fetchColumn();
    }

    $insContent = $pdo->prepare("
        INSERT INTO entity_content
        (entity_link_id, content_type, file_name, mime_type, file_size,
         metadata, created_by, updated_by)
        VALUES (:link, :ctype, :fname, :mime, :fsize, :meta, :cb, :ub)
        RETURNING id
    ");

    $inserted = [];
    foreach ($_FILES['files']['tmp_name'] as $i => $tmp) {
        $origName = basename($_FILES['files']['name'][$i]);
        $mime = $_FILES['files']['type'][$i] ?: 'application/octet-stream';
        $size = (int)$_FILES['files']['size'][$i];

        // Безопасное имя
        $ext = pathinfo($origName, PATHINFO_EXTENSION);
        $safeName = uniqid('media_', true) . ($ext ? '.' . $ext : '');
        $target = "$uploadDir/$safeName";
        if (!move_uploaded_file($tmp, $target)) continue;

        // Определяем тип
        $contentType = 'file';
        if (strpos($mime, 'image/') === 0) $contentType = 'image';
        elseif (strpos($mime, 'video/') === 0) $contentType = 'video';
        elseif (strpos($mime, 'audio/') === 0) $contentType = 'audio';

        $url = "/uploads/projects/$projectId/$category/$safeName";
        $meta = json_encode(['category' => $category, 'url' => $url], JSON_UNESCAPED_UNICODE);

        $insContent->execute([
            ':link' => $linkId,
            ':ctype' => $contentType,
            ':fname' => $safeName,
            ':mime' => $mime,
            ':fsize' => $size,
            ':meta' => $meta,
            ':cb' => $userId,
            ':ub' => $userId
        ]);
        $inserted[] = ['id' => $insContent->fetchColumn(), 'url' => $url];
    }

    $pdo->commit();
    echo json_encode(['success' => true, 'files' => $inserted], JSON_UNESCAPED_UNICODE);

} catch (Exception $e) {
    $pdo->rollBack();
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => $e->getMessage()]);
}