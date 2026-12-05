<?php
// api/v1/projects/resources.php
require_once __DIR__ . '/../../../config/database.php';
$pdo = getPDOConnection();

$projectId = (int)($_GET['project_id'] ?? 0);

function fetchNeeds($pdo, $projectId, $needCode) {
    $stmt = $pdo->prepare("
        SELECT n.id, n.description AS name, n.quantity, n.unit, n.amount,
               n.currency_id, n.is_critical,
               f.title AS function_name,
               mrt.category AS mat_category
        FROM needs n
        LEFT JOIN functions f ON n.function_id = f.id
        LEFT JOIN matresource_types mrt ON n.matresource_type_id = mrt.id
        WHERE n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project')
          AND n.owner_id = :id
          AND n.need_type_id = (SELECT id FROM need_types WHERE code = :code)
          AND n.deleted_at IS NULL
        ORDER BY n.priority, n.created_at
    ");
    $stmt->execute([':id'=>$projectId, ':code'=>$needCode]);
    return $stmt->fetchAll(PDO::FETCH_ASSOC);
}

// Финансы из кампании
$campaignStmt = $pdo->prepare("
    SELECT fc.target_amount, fc.collected_amount, fc.donor_count
    FROM fundraising_campaigns fc
    JOIN entity_links el ON fc.owner_link_id = el.id
    WHERE el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
      AND el.target_entity_id = :id
      AND fc.status = 'active'
    LIMIT 1
");
$campaignStmt->execute([':id'=>$projectId]);
$campaign = $campaignStmt->fetch(PDO::FETCH_ASSOC) ?: [];

// Статьи бюджета
$budgetStmt = $pdo->prepare("
    SELECT cbi.title AS name, cbi.estimated_amount AS amount, cbi.status
    FROM campaign_budget_items cbi
    JOIN fundraising_campaigns fc ON cbi.campaign_id = fc.id
    JOIN entity_links el ON fc.owner_link_id = el.id
    WHERE el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
      AND el.target_entity_id = :id
");
$budgetStmt->execute([':id'=>$projectId]);

// Донатеры
$donorsStmt = $pdo->prepare("
    SELECT DISTINCT a.nickname AS name, '' AS role
    FROM donations d
    JOIN fundraising_campaigns fc ON d.campaign_id = fc.id
    JOIN entity_links el ON fc.owner_link_id = el.id
    LEFT JOIN actors a ON d.donor_id = a.id
    WHERE el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
      AND el.target_entity_id = :id
      AND d.status = 'completed'
    LIMIT 20
");
$donorsStmt->execute([':id'=>$projectId]);

echo json_encode([
    'success' => true,
    'functions' => fetchNeeds($pdo, $projectId, 'function'),
    'materials' => fetchNeeds($pdo, $projectId, 'matresource'),
    'locations' => fetchNeeds($pdo, $projectId, 'venue'),
    'finances'  => fetchNeeds($pdo, $projectId, 'finresource'),
    'required_funds' => $campaign['target_amount'] ?? 0,
    'collected_funds' => $campaign['collected_amount'] ?? 0,
    'supporters' => $donorsStmt->fetchAll(PDO::FETCH_ASSOC),
    'finance_items' => $budgetStmt->fetchAll(PDO::FETCH_ASSOC),
], JSON_UNESCAPED_UNICODE);