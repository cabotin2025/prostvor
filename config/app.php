<?php
// config/app.php - Общие настройки приложения
define('APP_NAME', 'PROSTVOR');
define('APP_VERSION', '2.0.0');
define('APP_ENV', 'development'); // development, production, testing
define('APP_DEBUG', true);
define('APP_URL', 'http://localhost:8000');
define('APP_TIMEZONE', 'UTC');

// Настройки сессии
ini_set('session.cookie_httponly', 1);
ini_set('session.use_only_cookies', 1);
ini_set('session.cookie_secure', APP_ENV === 'production');

// Пути
define('BASE_PATH', dirname(__DIR__));
define('PUBLIC_PATH', BASE_PATH . '/public');
define('UPLOAD_PATH', PUBLIC_PATH . '/uploads');

// Настройки загрузки файлов
define('MAX_FILE_SIZE', 10 * 1024 * 1024); // 10MB
define('ALLOWED_EXTENSIONS', ['jpg', 'jpeg', 'png', 'gif', 'pdf', 'doc', 'docx']);

date_default_timezone_set(APP_TIMEZONE);
?>