// HomePage.js - РАБОЧАЯ ВЕРСИЯ
console.log("HomePage загружен (рабочая версия)");

const HomePage = {
    init: function() {
        console.log("🏠 Инициализация главной страницы");
        this.setupCitySelector();
        this.setupHexagonButtons();
        this.setupSidebarPanels();
        this.setupCommunications();
    },
    
    setupCitySelector: function() {
        const cityName = document.getElementById('cityName');
        const cityDropdown = document.getElementById('cityDropdown');
        
        if (!cityName || !cityDropdown) {
            console.log("❌ Селектор городов не найден");
            return;
        }
        
        const cities = [
            'Москва', 'Санкт-Петербург', 'Казань', 'Уфа', 
            'Екатеринбург', 'Красноярск', 'Новосибирск', 
            'Иркутск', 'Чита', 'Хабаровск', 'Владивосток',
            'Улан-Удэ', 'Козельск'
        ];
        
        // Очищаем и заполняем список
        cityDropdown.innerHTML = '';
        
        cities.forEach(city => {
            const item = document.createElement('div');
            item.className = 'city-item';
            item.setAttribute('data-city', city);
            item.setAttribute('role', 'option');
            item.textContent = city;
            cityDropdown.appendChild(item);
        });
        
        // Добавляем поле для нового города
        const addCityDiv = document.createElement('div');
        addCityDiv.className = 'add-city';
        addCityDiv.innerHTML = `
            <input type="text" id="newCityInput" placeholder="Добавить город" aria-label="Введите название города">
            <button id="addCityBtn" aria-label="Добавить город">+</button>
        `;
        cityDropdown.appendChild(addCityDiv);
        
        // Загружаем сохраненный город
        const savedCity = localStorage.getItem('selectedCity');
        if (savedCity) {
            cityName.textContent = savedCity;
        }
        
        // Обработчики
        cityName.onclick = function(e) {
            e.stopPropagation();
            cityDropdown.classList.toggle('show');
        };
        
        document.querySelectorAll('.city-item').forEach(item => {
            item.onclick = function() {
                const city = this.getAttribute('data-city');
                cityName.textContent = city;
                cityDropdown.classList.remove('show');
                localStorage.setItem('selectedCity', city);
            };
        });
        
        document.getElementById('addCityBtn')?.addEventListener('click', function() {
            const input = document.getElementById('newCityInput');
            const newCity = input.value.trim();
            if (newCity && !cities.includes(newCity)) {
                cities.push(newCity);
                localStorage.setItem('customCities', JSON.stringify(cities));
                HomePage.setupCitySelector(); // перезагружаем
            }
            input.value = '';
        });
        
        document.addEventListener('click', function() {
            cityDropdown.classList.remove('show');
        });
        
        console.log("✅ Селектор городов настроен");
    },
    
    setupHexagonButtons: function() {
        const buttons = {
            'projectsBtn': '/Projects.html',
            'ideasBtn': '/Ideas.html',
            'actorsBtn': '/actors.html',
            'resourcesBtn': '/resources.html',
            'topicsBtn': '/topics.html',
            'eventsBtn': '/events.html'
        };
        
        Object.entries(buttons).forEach(([id, url]) => {
            const btn = document.getElementById(id);
            if (btn) {
                btn.onclick = () => {
                    window.location.href = url;
                };
            } else {
                console.log(`❌ Кнопка ${id} не найдена`);
            }
        });
        
        // Ссылка "Как это работает"
        const howItWorks = document.getElementById('howItWorksLink');
        if (howItWorks) {
            howItWorks.onclick = (e) => {
                e.preventDefault();
                window.location.href = '/HowItWorks.html';
            };
        }
        
        console.log("✅ Шестиугольные кнопки настроены");
    },
    
    setupSidebarPanels: function() {
        const panels = document.querySelectorAll('.sidebar-panel');
        
        panels.forEach(panel => {
            const label = panel.querySelector('.panel-label');
            if (!label) return;
            
            label.onclick = function(e) {
                e.stopPropagation();
                
                // Закрываем другие панели
                panels.forEach(p => {
                    if (p !== panel) p.classList.remove('active');
                });
                
                panel.classList.toggle('active');
            };
        });
        
        // Закрытие при клике вне панели
        document.addEventListener('click', function(e) {
            if (!e.target.closest('.sidebar-panel')) {
                panels.forEach(p => p.classList.remove('active'));
            }
        });
        
        console.log("✅ Боковые панели настроены");
    },
    
    setupCommunications: function() {
        // Левая часть - кнопки действий
        const commButtons = document.querySelectorAll('.comm-icon-button');
        
        commButtons.forEach(btn => {
            btn.onclick = function() {
                const type = this.dataset.type;
                alert(`Функция "${type}" будет доступна после выбора элемента`);
            };
        });
        
        // Правая часть - просмотр списков
        const rightIcons = document.querySelectorAll('.comm-right-icon');
        
        rightIcons.forEach(icon => {
            icon.onclick = function() {
                const type = this.dataset.type;
                alert(`Список "${type}" пока пуст`);
            };
        });
        
        console.log("✅ Блок коммуникаций настроен");
    }
};

window.HomePage = HomePage;
