<?php
// test-db.php - проверка подключения к БД
require_once __DIR__ . '/../config/database.php';

echo "<!DOCTYPE html>
<html>
<head>
    <title>Тест подключения к БД</title>
    <style>
        body { font-family: monospace; padding: 20px; background: #1e1e1e; color: #d4d4d4; }
        .success { color: #4ec9b0; }
        .error { color: #f14c4c; }
        .info { color: #9cdcfe; }
        pre { background: #2d2d2d; padding: 10px; border-radius: 5px; overflow-x: auto; }
        .section { margin: 20px 0; padding: 15px; border: 1px solid #444; border-radius: 8px; }
    </style>
</head>
<body>
    <h1>🔍 Проверка подключения к базе данных</h1>";

try {
    // 1. Проверяем загрузку конфигурации
    echo "<div class='section'>";
    echo "<h2>📁 1. Проверка конфигурации</h2>";
    echo "<p>Файл database.php загружен</p>";
    
    // 2. Проверяем подключение
    echo "<h2>🔌 2. Подключение к PostgreSQL</h2>";
    $pdo = getPDOConnection();
    echo "<p class='success'>✅ Подключение успешно!</p>";
    
    // 3. Информация о сервере
    echo "<h2>📊 3. Информация о сервере</h2>";
    $version = $pdo->query("SELECT version()")->fetchColumn();
    echo "<pre>" . htmlspecialchars($version) . "</pre>";
    
    // 4. Список таблиц
    echo "<h2>📋 4. Таблицы в базе данных</h2>";
    $tables = $pdo->query("
        SELECT table_name 
        FROM information_schema.tables 
        WHERE table_schema = 'public' 
        ORDER BY table_name
    ")->fetchAll(PDO::FETCH_COLUMN);
    
    if (count($tables) > 0) {
        echo "<ul>";
        foreach ($tables as $table) {
            echo "<li class='info'>📄 " . htmlspecialchars($table) . "</li>";
        }
        echo "</ul>";
        echo "<p>Всего таблиц: <strong>" . count($tables) . "</strong></p>";
    } else {
        echo "<p class='error'>❌ Таблицы не найдены. Возможно, база данных не инициализирована.</p>";
    }
    
    // 5. Проверка таблицы projects
    echo "<h2>📁 5. Проверка таблицы projects</h2>";
    $checkProjects = $pdo->query("
        SELECT COUNT(*) as count 
        FROM information_schema.tables 
        WHERE table_name = 'projects' AND table_schema = 'public'
    ")->fetch(PDO::FETCH_ASSOC);
    
    if ($checkProjects['count'] > 0) {
        echo "<p class='success'>✅ Таблица 'projects' существует</p>";
        
        // Количество записей
        $count = $pdo->query("SELECT COUNT(*) FROM projects WHERE deleted_at IS NULL")->fetchColumn();
        echo "<p>📊 Записей в projects: <strong>" . $count . "</strong></p>";
        
        // Показываем первые 5 проектов
        if ($count > 0) {
            echo "<h3>📋 Первые 5 проектов:</h3>";
            $stmt = $pdo->query("
                SELECT project_id, title, created_at 
                FROM projects 
                WHERE deleted_at IS NULL 
                LIMIT 5
            ");
            $projects = $stmt->fetchAll(PDO::FETCH_ASSOC);
            echo "<table border='1' cellpadding='8' cellspacing='0' style='border-collapse: collapse; width: 100%;'>";
            echo "<tr><th>ID</th><th>Название</th><th>Дата создания</th></tr>";
            foreach ($projects as $project) {
                echo "<tr>";
                echo "<td>" . htmlspecialchars($project['project_id']) . "</td>";
                echo "<td>" . htmlspecialchars($project['title']) . "</td>";
                echo "<td>" . htmlspecialchars($project['created_at']) . "</td>";
                echo "</tr>";
            }
            echo "</table>";
        } else {
            echo "<p class='error'>⚠️ В таблице projects нет записей</p>";
        }
    } else {
        echo "<p class='error'>❌ Таблица 'projects' не найдена. Проверьте структуру БД.</p>";
    }
    
    // 6. Проверка таблицы actor_statuses
    echo "<h2>👥 6. Проверка статусов пользователей</h2>";
    $checkStatuses = $pdo->query("
        SELECT COUNT(*) as count 
        FROM information_schema.tables 
        WHERE table_name = 'actor_statuses' AND table_schema = 'public'
    ")->fetch(PDO::FETCH_ASSOC);
    
    if ($checkStatuses['count'] > 0) {
        echo "<p class='success'>✅ Таблица 'actor_statuses' существует</p>";
        $statuses = $pdo->query("SELECT actor_status_id, status FROM actor_statuses ORDER BY actor_status_id")->fetchAll();
        echo "<ul>";
        foreach ($statuses as $status) {
            echo "<li>ID: {$status['actor_status_id']} - {$status['status']}</li>";
        }
        echo "</ul>";
    } else {
        echo "<p class='error'>❌ Таблица 'actor_statuses' не найдена</p>";
    }
    
    echo "</div>";
    
} catch (PDOException $e) {
    echo "<div class='section'>";
    echo "<h2 class='error'>❌ Ошибка подключения к базе данных</h2>";
    echo "<pre class='error'>" . htmlspecialchars($e->getMessage()) . "</pre>";
    echo "</div>";
} catch (Exception $e) {
    echo "<div class='section'>";
    echo "<h2 class='error'>❌ Общая ошибка</h2>";
    echo "<pre class='error'>" . htmlspecialchars($e->getMessage()) . "</pre>";
    echo "</div>";
}

echo "</body></html>";