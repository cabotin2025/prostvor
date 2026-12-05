<?php
// config/database.php - версия с поддержкой .env

// Загружаем переменные из .env если файл существует
if (file_exists(__DIR__ . '/../.env')) {
    $lines = file(__DIR__ . '/../.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
    foreach ($lines as $line) {
        if (strpos($line, '=') !== false && strpos($line, '#') !== 0) {
            list($key, $value) = explode('=', $line, 2);
            putenv("$key=$value");
            $_ENV[$key] = $value;
        }
    }
}

class DatabaseConfig {
    // PostgreSQL настройки из переменных окружения
    const HOST = 'localhost';
    const PORT = '5432';
    const DB_NAME = 'creative_center_db';
    const USERNAME = 'postgres';
    const PASSWORD = '123456';
    const CHARSET = 'UTF8';
    
    public static function getDSN() {
        $host = getenv('DB_HOST') ?: self::HOST;
        $port = getenv('DB_PORT') ?: self::PORT;
        $dbname = getenv('DB_NAME') ?: self::DB_NAME;
        
        return "pgsql:host=$host;port=$port;dbname=$dbname";
    }
    
    public static function getUser() {
        return getenv('DB_USER') ?: self::USERNAME;
    }
    
    public static function getPassword() {
        return getenv('DB_PASS') ?: self::PASSWORD;
    }
    
    public static function getConnectionParams() {
        return [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
            PDO::ATTR_PERSISTENT => false
        ];
    }
}

function getPDOConnection() {
    static $pdo = null;
    
    if ($pdo === null) {
        try {
            $pdo = new PDO(
                DatabaseConfig::getDSN(),
                DatabaseConfig::getUser(),
                DatabaseConfig::getPassword(),
                DatabaseConfig::getConnectionParams()
            );
            
            $pdo->exec("SET NAMES 'UTF8'");
            $pdo->exec("SET TIME ZONE 'UTC'");
            
        } catch(PDOException $e) {
            error_log("❌ Ошибка подключения к PostgreSQL: " . $e->getMessage());
            throw new Exception("Database connection failed");
        }
    }
    
    return $pdo;
}

// Глобальная переменная
try {
    $pdo = getPDOConnection();
} catch (Exception $e) {
    // В разработке можно показывать ошибку, в продакшене - логировать
    if (getenv('APP_ENV') === 'development') {
        echo "<!-- DB Connection Error: " . $e->getMessage() . " -->";
    }
}
?>