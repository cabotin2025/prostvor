// public/js/managers/StatusManager.js
class StatusManager {
    constructor() {
        console.log('StatusManager инициализирован');
        this.userStatus = 'guest';
    }
    
    getStatus() {
        return this.userStatus;
    }
}

window.statusManager = new StatusManager();
