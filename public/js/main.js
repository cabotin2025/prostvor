// main.js - исправленные пути API
(function() {
    console.log("🚀 main.js загружен");
    
    function isAuthenticated() {
        const token = localStorage.getItem('auth_token');
        const userData = localStorage.getItem('user_data');
        return !!(token && userData);
    }
    
    function getUserData() {
        const userData = localStorage.getItem('user_data');
        if (userData) {
            try {
                return JSON.parse(userData);
            } catch (e) {
                console.error('Ошибка парсинга user_data', e);
                return null;
            }
        }
        return null;
    }
    
    // Получение статуса из БД
    async function fetchUserStatus() {
        const token = localStorage.getItem('auth_token');
        if (!token) return null;
        
        try {
            const response = await fetch('/api/v1/auth/status.php', {
                headers: { 'Authorization': 'Bearer ' + token }
            });
            const data = await response.json();
            if (data.success && data.current_status) {
                return data.current_status;
            }
            return null;
        } catch (err) {
            console.error('Ошибка получения статуса:', err);
            return null;
        }
    }
    
    // Обновление счетчиков
    async function updateCommunicationCounters() {
        const token = localStorage.getItem('auth_token');
        if (!token) return;
        
        try {
            const response = await fetch('/api/v1/user/counters.php', {
                headers: { 'Authorization': 'Bearer ' + token }
            });
            const data = await response.json();
            
            if (data.success) {
                document.querySelectorAll('.comm-right-icon').forEach(icon => {
                    const type = icon.dataset.type;
                    const counter = icon.querySelector('.comm-counter');
                    if (counter && data[type] !== undefined) {
                        counter.textContent = data[type];
                    }
                });
            }
        } catch (err) {
            console.error('Ошибка загрузки счетчиков:', err);
        }
    }
    
    // Обновление интерфейса
    async function updateUIForAuth() {
        const authenticated = isAuthenticated();
        const user = getUserData();
        
        console.log(authenticated ? "👤 Авторизованный пользователь" : "👥 Гость");
        
        const sidebarPanels = document.getElementById('sidebarPanels');
        if (sidebarPanels) {
            sidebarPanels.style.display = authenticated ? 'block' : 'none';
        }
        
        const communicationsBlock = document.getElementById('communicationsBlock');
        if (communicationsBlock) {
            communicationsBlock.style.display = authenticated ? 'flex' : 'none';
            if (authenticated) {
                updateCommunicationCounters();
            }
        }
        
        const enterBtn = document.getElementById('enterRegisterButton');
        if (enterBtn) {
            if (authenticated && user) {
                await updateEnterButtonToProfile(enterBtn, user);
            } else {
                restoreEnterButton(enterBtn);
            }
        }
        
        if (authenticated && document.querySelector('.content-frame')) {
            document.body.classList.add('has-content');
        } else {
            document.body.classList.remove('has-content');
        }
    }
    
    // Обновление кнопки на профиль
    async function updateEnterButtonToProfile(button, user) {
        const status = await fetchUserStatus();
        
        let iconPath = '/images/PersActor.svg';
        if (user.actor_type_id === 2) iconPath = '/images/CommActor.svg';
        if (user.actor_type_id === 3) iconPath = '/images/OrgActor.svg';
        
        document.documentElement.style.setProperty('--user-color-frame', user.color_frame || '#FF6B6B');
        
        button.innerHTML = `
            <div class="user-display-button-content">
                <div class="user-icon">
                    <img src="${iconPath}" alt="Иконка участника">
                </div>
                <div class="user-info">
                    <div class="user-nickname">${user.nickname || 'Пользователь'}</div>
                    <div class="user-status">
                        <span class="user-status-with-badge">
                            <span class="status-badge ${status?.name === 'Руководитель ТЦ' ? 'purple' : 'yellow'}"></span>
                            ${status?.name || 'Участник ТЦ'}
                        </span>
                    </div>
                </div>
            </div>
        `;
        
        button.classList.add('user-display-button');
        
        let userContainer = button.parentElement.querySelector('.user-container');
        if (!userContainer) {
            userContainer = document.createElement('div');
            userContainer.className = 'user-container';
            const parent = button.parentNode;
            parent.insertBefore(userContainer, button);
            userContainer.appendChild(button);
        }
        
        if (!userContainer.querySelector('.logout-button-under')) {
            const logoutBtn = document.createElement('button');
            logoutBtn.className = 'logout-button-under';
            logoutBtn.textContent = 'Выйти';
            logoutBtn.addEventListener('click', (e) => {
                e.preventDefault();
                if (confirm('Вы уверены, что хотите выйти?')) {
                    localStorage.removeItem('auth_token');
                    localStorage.removeItem('user_data');
                    window.location.reload();
                }
            });
            userContainer.appendChild(logoutBtn);
        }
    }
    
    function restoreEnterButton(button) {
        const userContainer = button.parentElement?.querySelector('.user-container');
        if (userContainer) {
            const parent = userContainer.parentNode;
            parent.insertBefore(button, userContainer);
            userContainer.remove();
        }
        
        button.classList.remove('user-display-button');
        button.innerHTML = '<img src="/images/enter-reg.svg" alt="Войти/Зарегистрироваться" class="enter-button-img">';
        
        const newBtn = button.cloneNode(true);
        button.parentNode.replaceChild(newBtn, button);
        newBtn.addEventListener('click', () => window.location.href = '/enter-reg');
    }
    
    function initSidebarPanels() {
        const panels = document.querySelectorAll('.sidebar-panel');
        panels.forEach(panel => {
            const label = panel.querySelector('.panel-label');
            if (label) {
                label.addEventListener('click', (e) => {
                    e.stopPropagation();
                    panels.forEach(p => { if (p !== panel) p.classList.remove('active'); });
                    panel.classList.toggle('active');
                });
            }
            const closeBtn = panel.querySelector('.panel-close');
            if (closeBtn) {
                closeBtn.addEventListener('click', () => panel.classList.remove('active'));
            }
        });
        document.addEventListener('click', (e) => {
            if (!e.target.closest('.sidebar-panel')) {
                panels.forEach(panel => panel.classList.remove('active'));
            }
        });
    }
    
    const scripts = [
        "/js/core/config.js",
        "/js/core/api-service.js",
        "/js/auth/auth-check.js",
        "/js/auth/auth-permissions.js",
        "/js/managers/StatusManager.js",
        "/js/utils/statusHelper.js",
        "/js/services/CommunicationsService.js",
        "/js/services/CalendarService.js",
        "/js/services/TaskService.js",
        "/js/services/NotificationService.js",
        "/js/pages/HomePage.js",
        "/js/pages/ProjectMainPage.js"
    ];
    
    async function loadAll() {
        for (const src of scripts) {
            await new Promise((resolve) => {
                const script = document.createElement("script");
                script.src = src;
                script.onload = () => { console.log("✅ Загружен:", src); resolve(); };
                script.onerror = () => { console.warn("⚠️ Не удалось загрузить:", src); resolve(); };
                document.head.appendChild(script);
            });
        }
        
        console.log("✅ Все скрипты загружены");
        
        setTimeout(async () => {
            await updateUIForAuth();
            initSidebarPanels();
            if (window.HomePage) window.HomePage.init();
            if (isAuthenticated() && window.CommunicationsService) {
                window.CommunicationsService.init();
            }
        }, 500);
    }
    
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', loadAll);
    } else {
        loadAll();
    }
    
    window.ProstvorAuth = {
        isAuthenticated,
        getUserData,
        updateUIForAuth
    };
})();