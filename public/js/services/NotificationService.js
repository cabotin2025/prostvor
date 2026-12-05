// NotificationService.js
console.log("✅ NotificationService загружен");

const NotificationService = (function() {
    let notifications = [];
    
    function init() {
        console.log("NotificationService инициализирован");
        loadNotifications();
    }
    
    function loadNotifications() {
        // Заглушка - потом заменится на реальные данные
        notifications = [];
    }
    
    function getNotifications() {
        return notifications;
    }
    
    function addNotification(notification) {
        notifications.push(notification);
    }
    
    return {
        init: init,
        getNotifications: getNotifications,
        addNotification: addNotification
    };
})();

window.NotificationService = NotificationService;
