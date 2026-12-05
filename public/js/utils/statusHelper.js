// js/utils/statusHelper.js - Вспомогательные функции для работы со статусами

const StatusHelper = {
    // Получить отображаемый статус и цвет кружочка
    getDisplayStatus: function(statusId, statusName) {
        let displayStatus = 'Участник ТЦ';
        let badgeColor = null;
        
        switch(statusName) {
            case 'Руководитель глобального ТЦ':
                displayStatus = 'Руководитель ТЦ';
                badgeColor = 'purple';
                break;
            case 'Руководитель регионального ТЦ':
                displayStatus = 'Руководитель ТЦ';
                badgeColor = 'yellow';
                break;
            case 'Руководитель ТЦ':
                displayStatus = 'Руководитель ТЦ';
                break;
            case 'Куратор направления':
                displayStatus = 'Куратор направления';
                break;
            default:
                displayStatus = 'Участник ТЦ';
        }
        
        return { displayStatus, badgeColor };
    },
    
    // Получить HTML для статуса
    getStatusHTML: function(statusId, statusName) {
        const { displayStatus, badgeColor } = this.getDisplayStatus(statusId, statusName);
        
        if (badgeColor) {
            return `
                <div class="user-status-with-badge">
                    <span class="status-badge ${badgeColor}"></span>
                    <span>${displayStatus}</span>
                </div>
            `;
        } else {
            return `<span>${displayStatus}</span>`;
        }
    }
};

window.StatusHelper = StatusHelper;
