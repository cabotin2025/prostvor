// CommunicationsService.js - ИСПРАВЛЕННАЯ ВЕРСИЯ
console.log("CommunicationsService загружен");

const CommunicationsService = (function() {
    let currentItem = null;
    let currentPage = 'index';
    let user = null;
    
    function detectPage() {
        const path = window.location.pathname;
        if (path.includes('Projects.html')) return 'projects';
        if (path.includes('Ideas.html')) return 'ideas';
        if (path.includes('actors.html')) return 'actors';
        if (path.includes('topics.html')) return 'topics';
        if (path.includes('resources.html')) return 'resources';
        if (path.includes('events.html')) return 'events';
        return 'index';
    }
    
    function loadUser() {
        try {
            const userData = localStorage.getItem('user_data');
            if (userData) {
                user = JSON.parse(userData);
                console.log("👤 Пользователь загружен:", user.nickname);
            }
        } catch (error) {
            console.error('Ошибка загрузки пользователя:', error);
        }
    }
    
    async function updateCounters() {
        if (!user) return;
        
        try {
            const response = await fetch('/api/user/counters.php');
            
            if (response.ok) {
                const data = await response.json();
                
                const counters = document.querySelectorAll('.comm-right-icon .comm-counter');
                if (counters.length >= 3) {
                    counters[0].textContent = data.favorites || 0;
                    counters[1].textContent = data.notes || 0;
                    counters[2].textContent = data.bookmarks || 0;
                }
            }
        } catch (error) {
            console.warn('Не удалось обновить счетчики:', error.message);
        }
    }
    
    function init() {
        console.log("CommunicationsService инициализирован");
        currentPage = detectPage();
        loadUser();
        updateCounters();
        
        // Обновляем тексты кнопок в зависимости от страницы
        const texts = {
            'index': {
                favorite: 'добавить в избранное',
                note: 'добавить заметку',
                message: 'отправить сообщение',
                smile: 'положительная оценка'
            },
            'projects': {
                favorite: 'добавить Проект в избранное',
                note: 'добавить заметку о Проекте',
                message: 'отправить сообщение руководителю',
                smile: 'оценить Проект'
            }
        };
        
        const pageTexts = texts[currentPage] || texts.index;
        
        document.querySelectorAll('.comm-icon-button').forEach(btn => {
            const type = btn.dataset.type;
            const textEl = btn.querySelector('.comm-icon-text');
            if (textEl && pageTexts[type]) {
                textEl.textContent = pageTexts[type];
            }
        });
    }
    
    function setSelectedItem(id, name, extraData = {}) {
        currentItem = { id, name, ...extraData };
        console.log("🎯 Выбран элемент:", currentItem);
    }
    
    return {
        init: init,
        setSelectedItem: setSelectedItem
    };
})();

window.CommunicationsService = CommunicationsService;
