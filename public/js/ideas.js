// ideas.js - полная логика страницы идей

document.addEventListener('DOMContentLoaded', function() {
    let currentUser = null;
    let currentIdeaId = null;
    let allIdeas = [];
    let currentDetailDescription = '';
    let currentFilters = {
        search: '',
        direction: '',
        year: '',
        month: '',
        day: '',
        keyword: ''
    };
    
    // ============================================
    // ПОЛУЧЕНИЕ ДАННЫХ ПОЛЬЗОВАТЕЛЯ
    // ============================================
    
    function loadCurrentUser() {
        // Пробуем получить из разных мест
        try {
            // 1. Из user_data
            const userData = localStorage.getItem('user_data');
            if (userData) {
                const parsed = JSON.parse(userData);
                if (parsed && parsed.actor_id) {
                    currentUser = parsed;
                    console.log('✅ Пользователь загружен из user_data:', currentUser.nickname);
                    return true;
                }
            }
            
            // 2. Из auth_token через API
            const token = localStorage.getItem('auth_token');
            if (token) {
                // Асинхронно проверим токен
                fetch('/api/v1/auth/me.php', {
                    headers: {
                        'Authorization': 'Bearer ' + token
                    }
                })
                .then(response => response.json())
                .then(data => {
                    if (data.success && data.actor) {
                        currentUser = {
                            actor_id: data.actor.actor_id,
                            nickname: data.actor.nickname,
                            email: data.actor.email,
                            actor_type_id: data.actor.actor_type_id,
                            color_frame: data.actor.color_frame,
                            global_status: data.actor.actor_status,
                            status_id: data.actor.actor_status_id
                        };
                        localStorage.setItem('user_data', JSON.stringify(currentUser));
                        updateUserDisplay(); 
                        console.log('✅ Пользователь загружен из API:', currentUser.nickname);
                        // Перезагружаем комментарии если нужно
                        if (currentIdeaId) {
                            loadComments(currentIdeaId);
                        }
                    }
                })
                .catch(err => console.error('Ошибка загрузки пользователя:', err));
            }
            
            // 3. Из глобальной переменной, если есть
            if (window.currentActor && window.currentActor.id) {
                currentUser = window.currentActor;
                console.log('✅ Пользователь загружен из window.currentActor');
                return true;
            }
            
            return false;
        } catch (e) {
            console.error('Ошибка загрузки пользователя:', e);
            return false;
        }
    }
    
    // Загружаем пользователя синхронно
    loadCurrentUser();
    
    // Статусы для отображения (маппинг)
    const commercialTypeMap = {
        'commercial': 'Коммерческая',
        'non-commercial': 'Некоммерческая'
    };
    
    const publicTypeMap = {
        'public': 'Открытая',
        'non-public': 'Закрытая'
    };
    
    // ============================================
    // ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
    // ============================================
    
    function escapeHtml(text) {
        if (!text) return '';
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    }
    
    function formatDate(dateString) {
        if (!dateString) return '—';
        const date = new Date(dateString);
        return date.toLocaleDateString('ru-RU');
    }
    
    function getAuthorIconPath(authorType) {
        if (authorType === 1) return '/images/PersActor.svg';
        if (authorType === 2) return '/images/CommActor.svg';
        return '/images/OrgActor.svg';
    }
    
    /**
     * Преобразует PostgreSQL массив строк в JavaScript массив
     * Пример: '{keyword1,keyword2}' => ['keyword1', 'keyword2']
     */
    function parsePgArray(pgArray) {
        if (!pgArray) return [];
        if (Array.isArray(pgArray)) return pgArray;
        if (typeof pgArray !== 'string') return [];
        
        // Убираем фигурные скобки
        let content = pgArray.substring(1, pgArray.length - 1);
        if (content === '') return [];
        
        // Разбиваем по запятым, но учитываем возможные кавычки
        const result = [];
        let current = '';
        let inQuotes = false;
        
        for (let i = 0; i < content.length; i++) {
            const char = content[i];
            if (char === '"') {
                inQuotes = !inQuotes;
            } else if (char === ',' && !inQuotes) {
                result.push(current.trim());
                current = '';
            } else {
                current += char;
            }
        }
        result.push(current.trim());
        
        // Убираем кавычки из элементов
        return result.map(item => item.replace(/^"(.*)"$/, '$1'));
    }
    
    // Показать диалоговое окно подтверждения
    function showConfirmDialog(message, onYes, onNo) {
        const existingDialog = document.querySelector('.confirm-dialog-overlay');
        if (existingDialog) existingDialog.remove();
        
        const dialogOverlay = document.createElement('div');
        dialogOverlay.className = 'confirm-dialog-overlay';
        dialogOverlay.innerHTML = `
            <div class="confirm-dialog-content">
                <p>${escapeHtml(message)}</p>
                <div class="confirm-dialog-buttons">
                    <button class="confirm-dialog-yes">Да</button>
                    <button class="confirm-dialog-no">Нет</button>
                </div>
            </div>
        `;
        
        document.body.appendChild(dialogOverlay);
        
        const yesBtn = dialogOverlay.querySelector('.confirm-dialog-yes');
        const noBtn = dialogOverlay.querySelector('.confirm-dialog-no');
        
        yesBtn.addEventListener('click', () => {
            dialogOverlay.remove();
            if (onYes) onYes();
        });
        
        noBtn.addEventListener('click', () => {
            dialogOverlay.remove();
            if (onNo) onNo();
        });
    }
    
    // Функция показа модального окна с детальным описанием
    function showDetailDescriptionModal(description) {
        const existingModal = document.querySelector('.detail-view-modal-overlay');
        if (existingModal) existingModal.remove();
        
        const modalOverlay = document.createElement('div');
        modalOverlay.className = 'detail-view-modal-overlay';
        modalOverlay.innerHTML = `
            <div class="detail-view-modal-content">
                <h3>Детальное описание идеи</h3>
                <div class="detail-text">${escapeHtml(description) || 'Детальное описание отсутствует'}</div>
                <div style="text-align: right;">
                    <button class="detail-view-close">Закрыть</button>
                </div>
            </div>
        `;
        
        document.body.appendChild(modalOverlay);
        
        const closeBtn = modalOverlay.querySelector('.detail-view-close');
        closeBtn.addEventListener('click', () => {
            modalOverlay.remove();
        });
        
        modalOverlay.addEventListener('click', (e) => {
            if (e.target === modalOverlay) {
                modalOverlay.remove();
            }
        });
    }
    
    // Обновление отображения user-display в модальном окне
    function updateUserDisplay() {
        const suggestUserBlock = document.getElementById('suggestUserBlock');
        const commentUserBlock = document.getElementById('commentUserBlock');
        const addCommentBlock = document.getElementById('addCommentBlock');
        const guestNameInput = document.getElementById('guestNameInput');
        
        // Проверяем авторизацию по токену и данным пользователя
        const token = localStorage.getItem('auth_token');
        const isAuthorized = (currentUser && currentUser.actor_id) || token;
        
        if (isAuthorized) {
            // Если есть данные пользователя, показываем их
            if (currentUser && currentUser.actor_id) {
                const iconPath = currentUser.actor_type_id === 1 ? '/images/PersActor.svg' : 
                                (currentUser.actor_type_id === 2 ? '/images/CommActor.svg' : '/images/OrgActor.svg');
                const userHtml = `
                    <div class="user-display-button-content" style="border-color: ${currentUser.color_frame || '#A8E40A'};">
                        <div class="user-icon"><img src="${iconPath}" alt="Участник"></div>
                        <div class="user-info">
                            <div class="user-nickname">${escapeHtml(currentUser.nickname || 'Пользователь')}</div>
                            <div class="user-status">${escapeHtml(currentUser.global_status || 'Участник')}</div>
                        </div>
                    </div>
                `;
                if (suggestUserBlock) suggestUserBlock.innerHTML = userHtml;
                if (commentUserBlock) commentUserBlock.innerHTML = userHtml;
            } else {
                // Если данных нет, но есть токен - показываем загрузку
                const loadingHtml = `
                    <div class="user-display-button-content" style="border-color: #A8E40A;">
                        <div class="user-icon"><img src="/images/PersActor.svg" alt="Загрузка"></div>
                        <div class="user-info">
                            <div class="user-nickname">Загрузка...</div>
                            <div class="user-status">Авторизация</div>
                        </div>
                    </div>
                `;
                if (suggestUserBlock) suggestUserBlock.innerHTML = loadingHtml;
                if (commentUserBlock) commentUserBlock.innerHTML = loadingHtml;
            }
            
            if (guestNameInput) guestNameInput.style.display = 'none';
            if (addCommentBlock) addCommentBlock.style.display = 'flex';
        } else {
            const guestHtml = `
                <div class="user-display-button-content" style="border-color: #FF6B6B;">
                    <div class="user-icon"><img src="/images/guest.svg" alt="Гость"></div>
                    <div class="user-info">
                        <div class="user-nickname">Гость</div>
                        <div class="user-status">Гость</div>
                    </div>
                </div>
            `;
            if (suggestUserBlock) suggestUserBlock.innerHTML = guestHtml;
            if (commentUserBlock) commentUserBlock.innerHTML = guestHtml;
            if (guestNameInput) guestNameInput.style.display = 'block';
            if (addCommentBlock) addCommentBlock.style.display = 'none';
        }
    }
    
    // ============================================
    // ЗАГРУЗКА СПИСКА ИДЕЙ
    // ============================================
    
    async function loadIdeas() {
        const container = document.getElementById('ideasList');
        if (!container) return;
        
        container.innerHTML = '<div style="text-align: center; padding: 20px; color: #ccc;">Загрузка идей...</div>';
        
        try {
            let url = '/api/v1/ideas/index.php?limit=50';
            if (currentFilters.search) url += `&search=${encodeURIComponent(currentFilters.search)}`;
            if (currentFilters.direction) url += `&direction=${encodeURIComponent(currentFilters.direction)}`;
            if (currentFilters.year) url += `&year=${currentFilters.year}`;
            if (currentFilters.month) url += `&month=${currentFilters.month}`;
            if (currentFilters.day) url += `&day=${currentFilters.day}`;
            if (currentFilters.keyword) url += `&keyword=${encodeURIComponent(currentFilters.keyword)}`;
            
            const response = await fetch(url);
            const data = await response.json();
            
            if (data.success && data.data && data.data.length > 0) {
                allIdeas = data.data;
                renderIdeasList(allIdeas);
            } else {
                container.innerHTML = '<div style="text-align: center; padding: 20px; color: #ccc;">Идеи не найдены</div>';
            }
        } catch (err) {
            console.error('Ошибка загрузки идей:', err);
            container.innerHTML = '<div style="text-align: center; padding: 20px; color: #ff6666;">Ошибка загрузки идей</div>';
        }
    }
    
    function renderIdeasList(ideas) {
        const container = document.getElementById('ideasList');
        if (!container) return;
        
        if (!ideas.length) {
            container.innerHTML = '<div style="text-align: center; padding: 20px; color: #ccc;">Идеи не найдены</div>';
            return;
        }
        
        container.innerHTML = ideas.map(idea => `
            <div class="idea-item" data-id="${idea.id}">
                <div class="idea-item-title">${escapeHtml(idea.title)}</div>
                <div style="font-size: 10px; color: #A5BA3B; margin-top: 4px; padding-left: 10px;">
                    ${escapeHtml(idea.direction_name || 'Без направления')}
                </div>
                <div style="font-size: 10px; color: #ccc; margin-top: 2px; padding-left: 10px;">
                    ${formatDate(idea.created_at)}
                </div>
            </div>
        `).join('');
        
        document.querySelectorAll('.idea-item').forEach(item => {
            item.addEventListener('click', () => {
                document.querySelectorAll('.idea-item').forEach(i => i.classList.remove('selected'));
                item.classList.add('selected');
                loadIdeaDetails(item.dataset.id);
            });
        });
        
        if (ideas.length > 0 && !currentIdeaId) {
            const firstItem = document.querySelector('.idea-item');
            if (firstItem) {
                firstItem.classList.add('selected');
                loadIdeaDetails(firstItem.dataset.id);
            }
        }
    }
    
    // ============================================
    // ЗАГРУЗКА ДЕТАЛЕЙ ИДЕИ
    // ============================================
    
    async function loadIdeaDetails(ideaId) {
        currentIdeaId = ideaId;
        
        document.querySelectorAll('.idea-item').forEach(item => {
            item.classList.remove('selected');
            if (item.dataset.id == ideaId) {
                item.classList.add('selected');
            }
        });
        
        const titleElement = document.getElementById('ideaTitleDetail');
        const openPartElement = document.getElementById('ideaOpenPart');
        if (titleElement) titleElement.textContent = 'Загрузка...';
        if (openPartElement) openPartElement.textContent = 'Загрузка информации об идее...';
        
        try {
            const response = await fetch(`/api/v1/ideas/show.php?id=${ideaId}`);
            const data = await response.json();
            
            if (data.success) {
                const idea = data.data;
                const directions = data.directions || [];
                const canAccessClosed = data.can_access_closed === true;
                
                currentDetailDescription = idea.detail_description || '';
                
                let keywordsArray = [];
                if (idea.keywords) {
                    keywordsArray = parsePgArray(idea.keywords);
                }
                
                if (titleElement) titleElement.textContent = idea.title || 'Без названия';
                if (openPartElement) openPartElement.textContent = idea.open_part || 'Описание отсутствует';
                
                const dateElement = document.getElementById('ideaDateDetail');
                if (dateElement) dateElement.textContent = formatDate(idea.created_at);
                
                const directionElement = document.getElementById('ideaDirection');
                if (directionElement) directionElement.textContent = directions.map(d => d.name).join(', ') || '—';
                
                const typeElement = document.getElementById('ideaTypeDisplay');
                if (typeElement) {
                    const commercialText = commercialTypeMap[idea.commercial_type] || '—';
                    const publicText = publicTypeMap[idea.public_type] || '—';
                    typeElement.textContent = `${commercialText} / ${publicText}`;
                }
                
                const authorElement = document.getElementById('ideaAuthor');
                if (authorElement && idea.author_nickname) {
                    const iconPath = getAuthorIconPath(idea.author_type);
                    authorElement.innerHTML = `
                        <div class="user-display-button-content" style="border-color: ${idea.author_color || '#A8E40A'};">
                            <div class="user-icon">
                                <img src="${iconPath}" alt="Автор">
                            </div>
                            <div class="user-info">
                                <div class="user-nickname">${escapeHtml(idea.author_nickname)}</div>
                                <div class="user-status">${escapeHtml(idea.author_status_name || 'Автор идеи')}</div>
                            </div>
                        </div>
                    `;
                    authorElement.style.display = 'block';
                } else if (authorElement) {
                    authorElement.style.display = 'none';
                }
                
                if (keywordsArray.length > 0) {
                    const keywordHtml = `<div style="margin-top: 5px; display: flex; flex-wrap: wrap; gap: 5px;">
                        ${keywordsArray.map(k => `<span style="background: rgba(0,43,77,0.5); border-radius: 15px; padding: 2px 8px; font-size: 10px; color: #DCDCAA;">${escapeHtml(k)}</span>`).join('')}
                    </div>`;
                    const descriptionBox = document.querySelector('.idea-description-box');
                    if (descriptionBox) {
                        const existingKeywords = descriptionBox.querySelector('.keywords-container');
                        if (existingKeywords) existingKeywords.remove();
                        const keywordsDiv = document.createElement('div');
                        keywordsDiv.className = 'keywords-container';
                        keywordsDiv.innerHTML = keywordHtml;
                        descriptionBox.appendChild(keywordsDiv);
                    }
                }
                
                const publicType = idea.public_type;
                const closedPart = idea.closed_part;
                const closedPartDiv = document.getElementById('ideaClosedPart');
                const accessDot = document.getElementById('accessDot');
                const accessText = document.getElementById('accessText');
                const detailLink = document.getElementById('showDetailDescriptionLink');
                
                // Определяем, есть ли доступ к закрытой части
                const hasAccessToClosed = (publicType === 'public') || 
                                        canAccessClosed ||
                                        (currentUser && idea.author_id === currentUser.actor_id);
                
                if (closedPartDiv) {
                    if (publicType === 'public') {
                        if (closedPart) {
                            closedPartDiv.innerHTML = closedPart.replace(/\n/g, '<br>');
                        } else {
                            closedPartDiv.innerHTML = 'Подробное описание отсутствует';
                        }
                        closedPartDiv.classList.remove('blurred');
                        closedPartDiv.style.cursor = 'default';
                        if (accessDot) accessDot.classList.remove('closed');
                        if (accessText) accessText.textContent = 'открыто';
                    } else {
                        if (closedPart) {
                            closedPartDiv.innerHTML = closedPart.replace(/\n/g, '<br>');
                        } else {
                            closedPartDiv.innerHTML = 'Подробное описание отсутствует';
                        }
                        
                        if (hasAccessToClosed) {
                            closedPartDiv.classList.remove('blurred');
                            closedPartDiv.style.cursor = 'default';
                            if (accessDot) accessDot.classList.remove('closed');
                            if (accessText) accessText.textContent = 'открыто (по договору)';
                        } else {
                            closedPartDiv.classList.add('blurred');
                            closedPartDiv.style.cursor = 'pointer';
                            if (accessDot) accessDot.classList.add('closed');
                            if (accessText) accessText.textContent = 'скрыто';
                            
                            closedPartDiv.onclick = (e) => {
                                e.stopPropagation();
                                showConfirmDialog(
                                    'Хотите договориться с автором об открытии текста?',
                                    () => {
                                        alert('Форма заключения договора будет доступна позже');
                                    },
                                    () => {
                                        console.log('Пользователь отказался от открытия текста');
                                    }
                                );
                            };
                        }
                    }
                }
                
                // Управление ссылкой на детальное описание
                if (detailLink) {
                    const newLink = detailLink.cloneNode(true);
                    detailLink.parentNode.replaceChild(newLink, detailLink);
                    
                    const hasDetailDescription = currentDetailDescription && currentDetailDescription.trim().length > 0;
                    
                    if (hasAccessToClosed && hasDetailDescription) {
                        newLink.style.cursor = 'pointer';
                        newLink.style.color = '#5B9BD5';
                        newLink.style.opacity = '1';
                        newLink.removeEventListener('click', newLink.clickHandler);
                        newLink.addEventListener('click', (e) => {
                            e.preventDefault();
                            showDetailDescriptionModal(currentDetailDescription);
                        });
                    } else {
                        newLink.style.cursor = 'not-allowed';
                        newLink.style.color = '#666';
                        newLink.style.opacity = '0.5';
                        newLink.style.textDecoration = 'none';
                        
                        if (!hasAccessToClosed) {
                            newLink.title = 'Детальное описание доступно только при открытой идее или после заключения договора с автором';
                        } else if (!hasDetailDescription) {
                            newLink.title = 'Детальное описание отсутствует';
                        }
                        
                        newLink.addEventListener('click', (e) => {
                            e.preventDefault();
                            if (!hasAccessToClosed) {
                                alert('Детальное описание доступно только при открытой идее или после заключения договора с автором');
                            } else if (!hasDetailDescription) {
                                alert('Детальное описание отсутствует');
                            }
                        });
                    }
                }
                
                loadComments(ideaId);
                loadIdeaProjects(ideaId);
            } else {
                console.error('Ошибка загрузки идеи:', data.message);
                if (titleElement) titleElement.textContent = 'Ошибка загрузки';
                if (openPartElement) openPartElement.textContent = data.message || 'Не удалось загрузить информацию об идее';
            }
        } catch (err) {
            console.error('Ошибка загрузки деталей идеи:', err);
            const titleElement = document.getElementById('ideaTitleDetail');
            const openPartElement = document.getElementById('ideaOpenPart');
            if (titleElement) titleElement.textContent = 'Ошибка загрузки';
            if (openPartElement) openPartElement.textContent = 'Проверьте подключение к серверу: ' + err.message;
        }
    }
    
    // ============================================
    // КОММЕНТАРИИ
    // ============================================
    
    async function loadComments(ideaId) {
        try {
            const response = await fetch(`/api/v1/ideas/comments.php?id=${ideaId}&limit=20`);
            const data = await response.json();
            const container = document.getElementById('commentsList');
            
            if (!container) return;
            
            if (data.success && data.data && data.data.length) {
                container.innerHTML = data.data.map(comment => {
                    const date = new Date(comment.comment_date).toLocaleString('ru-RU');
                    const authorName = comment.author_nickname || 'Пользователь';
                    const authorStatus = comment.author_status_name || '';
                    
                    return `
                        <div class="comment-item">
                            <span class="comment-author-name">${escapeHtml(authorName)}</span>
                            ${authorStatus ? `<span class="comment-author-status">(${escapeHtml(authorStatus)})</span>` : ''}
                            <span class="comment-date">${date}</span>
                            <span class="comment-text">${escapeHtml(comment.comment_text)}</span>
                        </div>
                    `;
                }).join('');
            } else {
                container.innerHTML = '<div class="no-comments" style="text-align: center; color: #ccc; padding: 20px;">Нет комментариев</div>';
            }
        } catch (err) {
            console.error('Ошибка загрузки комментариев:', err);
        }
    }
    
    async function sendComment() {
        console.log('=== sendComment START ===');
        
        // Получаем токен
        let authToken = localStorage.getItem('auth_token');
        console.log('authToken from localStorage:', authToken ? 'present (length: ' + authToken.length + ')' : 'NOT FOUND');
        
        // Проверяем currentUser
        console.log('currentUser:', currentUser);
        
        // Если нет токена, пробуем получить из других мест
        if (!authToken) {
            // Пробуем получить из sessionStorage
            authToken = sessionStorage.getItem('auth_token');
            console.log('authToken from sessionStorage:', authToken ? 'present' : 'NOT FOUND');
        }
        
        // Если нет токена, перенаправляем на вход
        if (!authToken) {
            alert('Для добавления комментария необходимо авторизоваться');
            window.location.href = '/enter-reg';
            return;
        }
        
        if (!currentIdeaId) {
            alert('Сначала выберите идею');
            return;
        }
        
        const commentInput = document.getElementById('commentInput');
        const comment = commentInput ? commentInput.value.trim() : '';
        
        if (!comment) {
            alert('Введите комментарий');
            return;
        }
        
        console.log('Sending comment to idea ID:', currentIdeaId);
        console.log('Comment text:', comment);
        
        try {
            const url = `/api/v1/ideas/comments.php?id=${currentIdeaId}`;
            console.log('Request URL:', url);
            
            const response = await fetch(url, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': 'Bearer ' + authToken
                },
                body: JSON.stringify({ comment: comment })
            });
            
            console.log('Response status:', response.status);
            
            // Проверяем, не вернулся ли HTML вместо JSON
            const contentType = response.headers.get('content-type');
            console.log('Content-Type:', contentType);
            
            let data;
            if (contentType && contentType.includes('application/json')) {
                data = await response.json();
                console.log('Response data:', data);
            } else {
                const text = await response.text();
                console.error('Non-JSON response:', text.substring(0, 500));
                alert('Ошибка сервера. Пожалуйста, попробуйте позже.');
                return;
            }
            
            if (data.success) {
                if (commentInput) commentInput.value = '';
                loadComments(currentIdeaId);
                console.log('Comment sent successfully');
            } else {
                console.error('Server error:', data.message);
                alert(data.message || 'Ошибка отправки комментария');
            }
        } catch (err) {
            console.error('Error sending comment:', err);
            alert('Ошибка отправки комментария: ' + err.message);
        }
        
        console.log('=== sendComment END ===');
    }
    
    // ============================================
    // ПРОЕКТЫ НА ОСНОВЕ ИДЕИ
    // ============================================
    
    async function loadIdeaProjects(ideaId) {
        try {
            const response = await fetch(`/api/v1/ideas/projects.php?id=${ideaId}`);
            
            if (!response.ok) {
                console.warn('Проекты не найдены или API не доступен');
                const container = document.getElementById('projectsList');
                if (container) {
                    container.innerHTML = '<div class="no-projects" style="color: #ccc; padding: 10px 0; text-align: center;">Нет проектов</div>';
                }
                return;
            }
            
            const data = await response.json();
            const container = document.getElementById('projectsList');
            
            if (!container) return;
            
            if (data.success && data.data && data.data.length) {
                container.innerHTML = data.data.map(project => `
                    <a href="/projects/${project.id}" class="related-project-link">Проект «${escapeHtml(project.title)}»</a>
                `).join('');
            } else {
                container.innerHTML = '<div class="no-projects" style="color: #ccc; padding: 10px 0; text-align: center;">Нет проектов</div>';
            }
        } catch (err) {
            console.error('Ошибка загрузки проектов:', err);
            const container = document.getElementById('projectsList');
            if (container) {
                container.innerHTML = '<div class="no-projects" style="color: #ccc; padding: 10px 0; text-align: center;">Нет проектов</div>';
            }
        }
    }
    
    // ============================================
    // ПОИСК
    // ============================================
    
    function performSearch() {
        currentFilters.search = document.getElementById('searchTitle')?.value || '';
        currentFilters.direction = document.getElementById('searchDirection')?.value || '';
        currentFilters.year = document.getElementById('searchYear')?.value || '';
        currentFilters.month = document.getElementById('searchMonth')?.value || '';
        currentFilters.day = document.getElementById('searchDay')?.value || '';
        currentFilters.keyword = document.getElementById('searchKeyword')?.value || '';
        loadIdeas();
    }
    
    // ============================================
    // ПРЕДЛОЖЕНИЕ ИДЕИ (МОДАЛЬНОЕ ОКНО)
    // ============================================
    
    function initTypeSwitchers() {
        const commercialOptions = document.querySelectorAll('#commercialTypeSwitcher .type-option');
        const publicOptions = document.querySelectorAll('#publicTypeSwitcher .type-option');
        const commercialIndicator = document.getElementById('commercialIndicator');
        const publicIndicator = document.getElementById('publicIndicator');
        
        function updateCommercialIndicator(activeOption) {
            if (!commercialIndicator || !activeOption) return;
            const rect = activeOption.getBoundingClientRect();
            const parentRect = activeOption.parentElement.getBoundingClientRect();
            commercialIndicator.style.width = rect.width + 'px';
            commercialIndicator.style.left = (rect.left - parentRect.left) + 'px';
        }
        
        function updatePublicIndicator(activeOption) {
            if (!publicIndicator || !activeOption) return;
            const rect = activeOption.getBoundingClientRect();
            const parentRect = activeOption.parentElement.getBoundingClientRect();
            publicIndicator.style.width = rect.width + 'px';
            publicIndicator.style.left = (rect.left - parentRect.left) + 'px';
        }
        
        commercialOptions.forEach(opt => {
            opt.addEventListener('click', () => {
                commercialOptions.forEach(o => o.classList.remove('active'));
                opt.classList.add('active');
                updateCommercialIndicator(opt);
            });
        });
        
        publicOptions.forEach(opt => {
            opt.addEventListener('click', () => {
                publicOptions.forEach(o => o.classList.remove('active'));
                opt.classList.add('active');
                updatePublicIndicator(opt);
            });
        });
        
        const activeCommercial = document.querySelector('#commercialTypeSwitcher .type-option.active');
        const activePublic = document.querySelector('#publicTypeSwitcher .type-option.active');
        updateCommercialIndicator(activeCommercial);
        updatePublicIndicator(activePublic);
        
        window.addEventListener('resize', () => {
            const newActiveCommercial = document.querySelector('#commercialTypeSwitcher .type-option.active');
            const newActivePublic = document.querySelector('#publicTypeSwitcher .type-option.active');
            updateCommercialIndicator(newActiveCommercial);
            updatePublicIndicator(newActivePublic);
        });
    }
    
    function initDetailModal() {
        const modal = document.getElementById('detailModal');
        const openLink = document.getElementById('openDetailModalLink');
        const cancelBtn = document.getElementById('modalCancelBtn');
        const saveBtn = document.getElementById('modalSaveBtn');
        
        if (openLink) {
            openLink.addEventListener('click', (e) => {
                e.preventDefault();
                if (modal) modal.style.display = 'flex';
            });
        }
        
        if (cancelBtn) {
            cancelBtn.addEventListener('click', () => {
                if (modal) modal.style.display = 'none';
            });
        }
        
        if (saveBtn) {
            saveBtn.addEventListener('click', () => {
                if (modal) modal.style.display = 'none';
            });
        }
        
        window.addEventListener('click', (e) => {
            if (e.target === modal) {
                modal.style.display = 'none';
            }
        });
    }
    
    async function submitIdea() {
        const title = document.getElementById('suggestTitle').value.trim();
        const openPart = document.getElementById('suggestOpenPart').value.trim();
        const closedPart = document.getElementById('suggestClosedPart').value.trim();
        const detailDescription = document.getElementById('detailModalText').value.trim();
        
        if (!title) {
            alert('Введите название идеи');
            return;
        }
        
        if (!openPart) {
            alert('Введите краткое описание');
            return;
        }
        
        const commercialOption = document.querySelector('#commercialTypeSwitcher .type-option.active');
        const publicOption = document.querySelector('#publicTypeSwitcher .type-option.active');
        
        const commercialType = commercialOption ? commercialOption.dataset.type : 'non-commercial';
        const publicType = publicOption ? publicOption.dataset.type : 'public';
        
        const commercialTypeId = commercialType === 'commercial' ? 1 : 2;
        const publicTypeId = publicType === 'public' ? 1 : 2;
        
        const guestName = document.getElementById('guestNameInput').value.trim();
        
        const payload = {
            title: title,
            open_part: openPart,
            closed_part: closedPart,
            detail_description: detailDescription,
            commercial_type_id: commercialTypeId,
            public_type_id: publicTypeId,
            keywords: []
        };
        
        if (!currentUser && guestName) {
            payload.guest_name = guestName;
        }
        
        try {
            const response = await fetch('/api/v1/ideas/index.php', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': currentUser ? 'Bearer ' + localStorage.getItem('auth_token') : ''
                },
                body: JSON.stringify(payload)
            });
            const data = await response.json();
            
            if (data.success) {
                alert('Идея успешно предложена!');
                document.getElementById('suggestTitle').value = '';
                document.getElementById('suggestOpenPart').value = '';
                document.getElementById('suggestClosedPart').value = '';
                document.getElementById('detailModalText').value = '';
                closeSuggestModal();
                loadIdeas();
            } else {
                alert(data.message || 'Ошибка отправки идеи');
            }
        } catch (err) {
            console.error('Ошибка отправки идеи:', err);
            alert('Ошибка отправки идеи');
        }
    }
    
    const suggestModal = document.getElementById('suggestIdeaModal');
    const suggestIdeaBtn = document.getElementById('suggestIdeaBtn');
    const closeSuggestBtn = document.getElementById('closeSuggestModal');
    const cancelIdeaBtn = document.getElementById('cancelIdeaBtn');
    const submitIdeaBtn = document.getElementById('submitIdeaBtn');
    
    function openSuggestModal() {
        if (suggestModal) suggestModal.style.display = 'flex';
    }
    
    function closeSuggestModal() {
        if (suggestModal) suggestModal.style.display = 'none';
    }
    
    if (suggestIdeaBtn) {
        suggestIdeaBtn.addEventListener('click', (e) => {
            e.preventDefault();
            openSuggestModal();
        });
    }
    
    if (closeSuggestBtn) {
        closeSuggestBtn.addEventListener('click', closeSuggestModal);
    }
    
    if (cancelIdeaBtn) {
        cancelIdeaBtn.addEventListener('click', closeSuggestModal);
    }
    
    if (submitIdeaBtn) {
        submitIdeaBtn.addEventListener('click', submitIdea);
    }
    
    window.addEventListener('click', (e) => {
        if (e.target === suggestModal) {
            closeSuggestModal();
        }
    });
    
    const hideOpenPartToggle = document.getElementById('hideOpenPartToggle');
    const hideClosedPartToggle = document.getElementById('hideClosedPartToggle');
    const suggestOpenPart = document.getElementById('suggestOpenPart');
    const suggestClosedPart = document.getElementById('suggestClosedPart');
    
    if (hideOpenPartToggle && suggestOpenPart) {
        hideOpenPartToggle.addEventListener('click', () => {
            if (suggestOpenPart.style.display === 'none') {
                suggestOpenPart.style.display = 'block';
                hideOpenPartToggle.textContent = 'скрыть';
            } else {
                suggestOpenPart.style.display = 'none';
                hideOpenPartToggle.textContent = 'показать';
            }
        });
    }
    
    if (hideClosedPartToggle && suggestClosedPart) {
        hideClosedPartToggle.addEventListener('click', () => {
            if (suggestClosedPart.style.display === 'none') {
                suggestClosedPart.style.display = 'block';
                hideClosedPartToggle.textContent = 'скрыть';
            } else {
                suggestClosedPart.style.display = 'none';
                hideClosedPartToggle.textContent = 'показать';
            }
        });
    }
    
    // ============================================
    // ОБРАБОТЧИКИ КНОПОК
    // ============================================
    
    const searchBtn = document.getElementById('searchBtn');
    if (searchBtn) searchBtn.addEventListener('click', performSearch);
    
    const searchTitle = document.getElementById('searchTitle');
    if (searchTitle) searchTitle.addEventListener('keypress', (e) => { if (e.key === 'Enter') performSearch(); });
    
    const searchDirection = document.getElementById('searchDirection');
    if (searchDirection) searchDirection.addEventListener('keypress', (e) => { if (e.key === 'Enter') performSearch(); });
    
    const searchYear = document.getElementById('searchYear');
    if (searchYear) searchYear.addEventListener('keypress', (e) => { if (e.key === 'Enter') performSearch(); });
    
    const searchMonth = document.getElementById('searchMonth');
    if (searchMonth) searchMonth.addEventListener('keypress', (e) => { if (e.key === 'Enter') performSearch(); });
    
    const searchDay = document.getElementById('searchDay');
    if (searchDay) searchDay.addEventListener('keypress', (e) => { if (e.key === 'Enter') performSearch(); });
    
    const searchKeyword = document.getElementById('searchKeyword');
    if (searchKeyword) searchKeyword.addEventListener('keypress', (e) => { if (e.key === 'Enter') performSearch(); });
    
    const sendCommentBtn = document.getElementById('sendCommentBtn');
    if (sendCommentBtn) sendCommentBtn.addEventListener('click', sendComment);
    
    const createProjectFromIdeaBtn = document.getElementById('createProjectFromIdeaBtn');
    if (createProjectFromIdeaBtn) {
        createProjectFromIdeaBtn.addEventListener('click', () => {
            if (!currentIdeaId) {
                alert('Сначала выберите идею');
                return;
            }
            const token = localStorage.getItem('auth_token');
            if (!token) {
                alert('Для создания проекта необходимо авторизоваться');
                window.location.href = '/enter-reg';
                return;
            }
            window.location.href = `/project-main?idea_id=${currentIdeaId}`;
        });
    }
    
    // ============================================
    // ИНИЦИАЛИЗАЦИЯ
    // ============================================
    
    updateUserDisplay();
    initTypeSwitchers();
    initDetailModal();
    loadIdeas();
    
    // Периодически проверяем статус пользователя (каждые 30 секунд)
    setInterval(() => {
        loadCurrentUser();
        updateUserDisplay();
    }, 30000);
});