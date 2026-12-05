// nav-indicator.js - управление активным индикатором меню
(function() {
    console.log('🔧 Инициализация активного индикатора меню...');
    
    // Функция обновления позиции индикатора
    function updateActiveIndicator() {
        const activeLink = document.querySelector('.nav-link.active');
        const activeIndicator = document.getElementById('activeIndicator');
        
        if (!activeLink || !activeIndicator) {
            console.log('Активная ссылка или индикатор не найдены');
            return;
        }
        
        const navContainer = activeLink.closest('.nav-container');
        if (!navContainer) return;
        
        const linkRect = activeLink.getBoundingClientRect();
        const containerRect = navContainer.getBoundingClientRect();
        
        const left = linkRect.left - containerRect.left;
        const width = linkRect.width;
        
        activeIndicator.style.left = left + 'px';
        activeIndicator.style.width = width + 'px';
        activeIndicator.style.transition = 'all 0.3s ease';
        
        console.log(`Индикатор обновлен: left=${left}px, width=${width}px`);
    }
    
    // Функция установки активного пункта меню по текущему URL
    function setActiveMenuItem() {
        const currentPath = window.location.pathname;
        const navLinks = document.querySelectorAll('.nav-link');
        
        // Сначала убираем активный класс у всех
        navLinks.forEach(link => {
            link.classList.remove('active');
        });
        
        // Определяем активный пункт по URL
        let activeFound = false;
        
        navLinks.forEach(link => {
            const href = link.getAttribute('href');
            if (!href) return;
            
            // Точное совпадение
            if (href === currentPath) {
                link.classList.add('active');
                activeFound = true;
            }
            // Для главной страницы
            else if ((currentPath === '/' || currentPath === '') && href === '/') {
                link.classList.add('active');
                activeFound = true;
            }
            // Для страниц, начинающихся с пути (например, /projects и /projects/...)
            else if (href !== '/' && currentPath.startsWith(href) && href.length > 1) {
                link.classList.add('active');
                activeFound = true;
            }
        });
        
        // Если не нашли активный пункт, проверяем страницы из выпадающего меню
        if (!activeFound) {
            const dropdownItems = document.querySelectorAll('.dropdown-item');
            dropdownItems.forEach(item => {
                const href = item.getAttribute('href');
                if (href && href === currentPath) {
                    // Находим родительский пункт меню и активируем его
                    const parentNavItem = item.closest('.nav-item');
                    if (parentNavItem) {
                        const parentLink = parentNavItem.querySelector('.nav-link');
                        if (parentLink) {
                            parentLink.classList.add('active');
                            activeFound = true;
                        }
                    }
                }
            });
        }
        
        // Если всё ещё не нашли, активируем главную
        if (!activeFound && currentPath !== '/enter-reg') {
            const homeLink = document.querySelector('.nav-link[href="/"]');
            if (homeLink) {
                homeLink.classList.add('active');
            }
        }
        
        // Обновляем позицию индикатора после установки активного класса
        setTimeout(updateActiveIndicator, 50);
    }
    
    // Функция скрытия/показа элементов на странице авторизации
    function toggleHeaderElements() {
        const currentPath = window.location.pathname;
        const isAuthPage = currentPath === '/enter-reg' || currentPath === '/enter-reg.html';
        
        const citySelector = document.getElementById('citySelector');
        const navContainer = document.querySelector('.nav-container');
        const helpButton = document.getElementById('helpButton');
        const enterButton = document.getElementById('enterRegisterButton');
        
        if (isAuthPage) {
            // Скрываем элементы на странице авторизации
            if (citySelector) citySelector.style.visibility = 'hidden';
            if (navContainer) navContainer.style.visibility = 'hidden';
            if (helpButton) helpButton.style.visibility = 'hidden';
            if (enterButton) enterButton.style.visibility = 'hidden';
            console.log('🔒 Страница авторизации: элементы меню скрыты');
        } else {
            // Показываем элементы на других страницах
            if (citySelector) citySelector.style.visibility = 'visible';
            if (navContainer) navContainer.style.visibility = 'visible';
            if (helpButton) helpButton.style.visibility = 'visible';
            if (enterButton) enterButton.style.visibility = 'visible';
        }
    }
    
    // Следим за изменением URL (для SPA-подобных переходов)
    let lastUrl = window.location.href;
    function checkUrlChange() {
        const currentUrl = window.location.href;
        if (currentUrl !== lastUrl) {
            lastUrl = currentUrl;
            setTimeout(() => {
                setActiveMenuItem();
                toggleHeaderElements();
            }, 100);
        }
    }
    
    // Инициализация
    function init() {
        setActiveMenuItem();
        toggleHeaderElements();
        
        // Обновляем индикатор при загрузке и при изменении размера окна
        window.addEventListener('load', () => {
            setTimeout(updateActiveIndicator, 100);
        });
        window.addEventListener('resize', () => {
            setTimeout(updateActiveIndicator, 100);
        });
        
        // Следим за изменением URL (для переходов по ссылкам)
        setInterval(checkUrlChange, 200);
        
        // Также обновляем при кликах на ссылки
        document.addEventListener('click', function(e) {
            const link = e.target.closest('a');
            if (link && link.getAttribute('href') && !link.getAttribute('href').startsWith('#')) {
                setTimeout(() => {
                    setActiveMenuItem();
                    toggleHeaderElements();
                }, 150);
            }
        });
        
        console.log('✅ Активный индикатор меню инициализирован');
    }
    
    // Запускаем после загрузки DOM
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', init);
    } else {
        init();
    }
    
    // Экспортируем функции
    window.NavIndicator = {
        update: updateActiveIndicator,
        setActive: setActiveMenuItem
    };
})();