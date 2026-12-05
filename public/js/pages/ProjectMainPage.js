/**
 * ProjectMainPage.js — логика страницы проекта
 * Работает с существующей БД (без новых таблиц)
 * TODO: ПОМОЩНИК — точки интеграции обозначены
 */
(function () {
    'use strict';

    // ============================================
    // КОНСТАНТЫ
    // ============================================
    const STATUS_MAP = {
        initiation:   'Инициация',
        formation:    'Формирование',
        verification: 'Проверка',
        in_progres:   'В работе',
        paused:       'Приостановлено',
        completed:    'Завершено',
        deleted:      'Удалён'
    };

    const BUTTONS_CONFIG = [
        { id: 'InitBtn',  status: 'initiation',   label: 'Инициация',    prefix: 'Init'  },
        { id: 'VerBtn',   status: 'verification', label: 'Проверка',     prefix: 'Ver'   },
        { id: 'FormBtn',  status: 'formation',    label: 'Формирование', prefix: 'Form'  },
        { id: 'StartBtn', status: 'in_progres',   label: 'Запуск',       prefix: 'Start' },
        { id: 'StopBtn',  status: 'paused',       label: 'Приостановка', prefix: 'Stop'  },
        { id: 'CloseBtn', status: 'completed',    label: 'Закрытие',     prefix: 'Close' }
    ];

    const MEDIA_CATEGORIES = [
        { key: 'main_photo',   title: 'Основное фото',      required: true },
        { key: 'photo',        title: 'Фото' },
        { key: 'casting',      title: 'Фото для кастинга' },
        { key: 'video',        title: 'Видео' },
        { key: 'poster',       title: 'Афиша' },
        { key: 'program',      title: 'Программка' },
        { key: 'flyer',        title: 'Флаер' },
        { key: 'presentation', title: 'Презентация', disabled: true },
        { key: 'booklet',      title: 'Буклет' },
        { key: '_empty1',      title: '—', disabled: true },
        { key: '_empty2',      title: '—', disabled: true },
        { key: '_empty3',      title: '—', disabled: true },
        { key: 'publications', title: 'Публикации' },
        { key: '_empty4',      title: '—', disabled: true },
        { key: '_empty5',      title: '—', disabled: true },
        { key: '_empty6',      title: '—', disabled: true }
    ];

    const DOCUMENTS = [
        { name: 'Сценарий',           icon: '📄' },
        { name: 'Пьеса',              icon: '📄' },
        { name: 'Световая партитура', icon: '📄' },
        { name: 'Звуковая партитура', icon: '📄' },
        { name: 'Пробный ролик',      icon: '📄' },
        { name: 'Фото репетиций',     icon: '📄' },
        { name: 'Первые заготовки',   icon: '📄' },
        { name: 'Песня Маши',         icon: '📄' }
    ];

    // ============================================
    // ОСНОВНОЙ МОДУЛЬ
    // ============================================
    const ProjectMainPage = {
        projectId: null,
        project: null,
        currentStatus: null,
        currentUser: null,

        mediaData: { loaded: false },
        boardData: null,
        calendarData: [],

        // ============================================
        // ИНИЦИАЛИЗАЦИЯ
        // ============================================
        async init() {
            console.log('🚀 ProjectMainPage init');
            this.projectId = this.getProjectIdFromUrl();
            if (!this.projectId) {
                this.showError('ID проекта не указан');
                return;
            }

            this.loadCurrentUser();
            this.setupTabs();
            this.setupModals();

            await this.loadProject();
            await this.loadCalendar();
            await this.loadResources();
            await this.loadVerification();

            this.setupCommonHandlers();
        },

        getProjectIdFromUrl() {
            return new URLSearchParams(window.location.search).get('id');
        },

        loadCurrentUser() {
            try {
                const raw = localStorage.getItem('user_data');
                if (raw) this.currentUser = JSON.parse(raw);
            } catch (e) {
                console.warn('Не удалось загрузить пользователя', e);
            }
        },

        getAuthToken() {
            return localStorage.getItem('auth_token') || '';
        },

        getUserId() {
            return this.currentUser ? this.currentUser.id : 0;
        },

        // ============================================
        // ВКЛАДКИ
        // ============================================
        setupTabs() {
            document.querySelectorAll('.project-tab').forEach(tab => {
                tab.addEventListener('click', () => this.switchTab(tab.dataset.tab));
            });
        },

        async switchTab(tabName) {
            document.querySelectorAll('.project-tab').forEach(t => {
                t.classList.toggle('active', t.dataset.tab === tabName);
            });
            document.querySelectorAll('.tab-content').forEach(c => {
                c.classList.toggle('active', c.id === `tab-${tabName}`);
            });

            if (tabName === 'media' && !this.mediaData.loaded) {
                await this.loadMedia();
            }
            if (tabName === 'workspace' && !this.boardData) {
                await this.loadBoard();
            }
        },

        // ============================================
        // ЗАГРУЗКА ПРОЕКТА
        // ============================================
        async loadProject() {
            try {
                const res = await fetch(`/api/v1/projects/show.php?id=${this.projectId}`);
                const data = await res.json();
                if (!data.success) throw new Error(data.message || 'Ошибка загрузки');

                this.project = data.data;
                this.currentStatus = this.project.project_status;

                this.renderProjectInfo(data);
                this.renderStatusButtons();
                this.updateFieldsAvailability();
            } catch (err) {
                console.error(err);
                this.showError('Не удалось загрузить проект');
            }
        },

        renderProjectInfo(data) {
            const p = data.data;

            // Краткое название над вкладками
            document.getElementById('pageProjectTitle').textContent =
                p.short_title || p.title || 'Проект';

            // Основное название
            document.getElementById('projectTitleMain').textContent =
                p.full_title || p.title || '—';

            // Руководитель
            const dir = document.getElementById('projectDirectorDisplay');
            if (p.director_nickname) {
                dir.style.display = 'block';
                dir.innerHTML = `
                    <div class="user-display-button-content" style="background:#595959;border-color:#A8E40A;">
                        <div class="user-icon"><img src="/images/PersActor.svg" alt=""></div>
                        <div class="user-info">
                            <div class="user-nickname">${this.escape(p.director_nickname)}</div>
                            <div class="user-status">Руководитель проекта</div>
                        </div>
                    </div>`;
            }

            // Идея-основание
            if (data.idea && data.idea.title) {
                document.getElementById('ideaLinkBlock').style.display = 'flex';
                document.getElementById('ideaName').textContent = data.idea.title;
            }

            // Ключевые слова
            const kw = document.getElementById('projectKeywords');
            if (p.keywords) {
                const arr = Array.isArray(p.keywords)
                    ? p.keywords
                    : String(p.keywords).replace(/[{}"]/g, '').split(',').filter(Boolean);
                kw.textContent = arr.length ? arr.join(', ') : '—';
            } else {
                kw.textContent = '—';
            }

            // Направление / Статус / Тип
            document.getElementById('projectDirectionMain').textContent = p.direction_name || '—';
            document.getElementById('projectStatusMain').textContent =
                STATUS_MAP[this.currentStatus] || '—';

            let typeText = '';
            if (p.commercial_type) typeText += p.commercial_type;
            if (p.public_type) typeText += (typeText ? ' / ' : '') + p.public_type;
            document.getElementById('projectTypeMain').textContent = typeText || '—';

            // Описания
            document.getElementById('projectShortDesc').textContent =
                p.description || '—';
            document.getElementById('projectFullDesc').textContent =
                p.full_title ? (p.description || '—') : '—';

            // Финансы
            if (typeof data.required_funds !== 'undefined') {
                document.getElementById('requiredFundsMain').textContent =
                    this.formatMoney(data.required_funds);
            }
            if (typeof data.collected_funds !== 'undefined') {
                document.getElementById('collectedFundsMain').textContent =
                    this.formatMoney(data.collected_funds);
            }
        },

        // ============================================
        // КНОПКИ СТАТУСОВ
        // ============================================
        renderStatusButtons() {
            const col = document.getElementById('statusButtonsColumn');
            if (!col) return;
            col.innerHTML = '';

            BUTTONS_CONFIG.forEach(cfg => {
                const state = this.getButtonState(cfg.status);
                const img = this.getButtonSvg(cfg.prefix, state);

                const btn = document.createElement('button');
                btn.className = `status-btn ${state}`;
                btn.id = cfg.id;
                btn.dataset.status = cfg.status;
                btn.dataset.btn = cfg.prefix;
                btn.innerHTML = `
                    <div class="status-btn-content">
                        <img src="${img}" alt="${cfg.label}" class="btn-icon">
                        <span class="btn-label">${cfg.label}</span>
                    </div>
                    <span class="btn-tooltip">${this.getTooltip(state)}</span>`;

                if (state === 'ready') {
                    btn.addEventListener('click', () => this.onStatusButtonClick(cfg));
                }
                col.appendChild(btn);
            });
        },

        getButtonSvg(prefix, state) {
            const suffix = state === 'active' ? 'Active'
                         : state === 'ready' ? 'Ready'
                         : 'NoActive';
            return `/images/${prefix}Btn${suffix}.svg`;
        },

        getTooltip(state) {
            return state === 'active' ? 'Активно, выполняется'
                 : state === 'ready' ? 'Готовность к действию'
                 : 'Неактивно';
        },

        /**
         * Определяет состояние кнопки по текущему статусу проекта.
         * Правила из ТЗ.
         */
        getButtonState(buttonStatus) {
            const s = this.currentStatus;

            // Активна, если совпадает со статусом
            if (s === buttonStatus) return 'active';

            switch (buttonStatus) {
                case 'initiation':
                    if (s === 'completed') return 'ready';
                    if (s === 'in_progres' || s === 'paused') return 'noactive';
                    if (s !== 'initiation') return 'ready';
                    return 'noactive';

                case 'formation':
                    if (['initiation', 'verification', 'in_progres', 'paused'].includes(s)) {
                        return 'ready';
                    }
                    return 'noactive';

                case 'verification':
                    if (s === 'initiation' || s === 'formation') return 'ready';
                    return 'noactive';

                case 'in_progres':
                    if (s === 'formation' || s === 'paused') return 'ready';
                    return 'noactive';

                case 'paused':
                    if (s === 'in_progres') return 'ready';
                    return 'noactive';

                case 'completed':
                    if (s === 'in_progres' || s === 'paused') return 'ready';
                    return 'noactive';
            }
            return 'noactive';
        },

        async onStatusButtonClick(cfg) {
            const newStatus = cfg.status;

            // TODO: ПОМОЩНИК — точки интеграции
            if (newStatus === 'verification') {
                // TODO: ПОМОЩНИК.startVerification(projectId)
                this.showNotification(
                    'Функция проверки ИИ-агентом ПОМОЩНИК будет доступна позже',
                    'info'
                );
                return;
            }
            if (newStatus === 'in_progres') {
                // TODO: ПОМОЩНИК.startLaunch(projectId)
                this.showNotification(
                    'Функция запуска с проверкой ИИ-агентом ПОМОЩНИК будет доступна позже',
                    'info'
                );
                return;
            }

            // Особый случай: InitBtn в статусе completed → создание копии
            if (newStatus === 'initiation' && this.currentStatus === 'completed') {
                if (!confirm('Будет создан новый проект — копия текущего. Продолжить?')) return;
            } else {
                if (!confirm(`Изменить статус проекта на «${STATUS_MAP[newStatus]}»?`)) return;
            }

            try {
                const res = await fetch('/api/v1/projects/update-status.php', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        project_id: this.projectId,
                        status: newStatus,
                        user_id: this.getUserId()
                    })
                });
                const data = await res.json();
                if (!data.success) throw new Error(data.message);

                if (data.action === 'created_copy') {
                    this.showNotification('Создана копия проекта. Переход...', 'success');
                    setTimeout(() => {
                        window.location.href = `/pages/ProjectMain.html?id=${data.data.id}`;
                    }, 1200);
                    return;
                }

                this.currentStatus = newStatus;
                document.getElementById('projectStatusMain').textContent =
                    STATUS_MAP[newStatus];
                this.renderStatusButtons();
                this.updateFieldsAvailability();
                this.showNotification(`Статус изменён: «${STATUS_MAP[newStatus]}»`, 'success');
            } catch (err) {
                console.error(err);
                this.showError('Ошибка изменения статуса');
            }
        },

        /**
         * Блокировка/разблокировка полей в зависимости от статуса.
         */
        updateFieldsAvailability() {
            const s = this.currentStatus;
            const keyFields   = ['projectTitleMain', 'projectDirectionMain',
                                 'projectTypeMain', 'projectShortDesc'];
            const otherFields = ['projectFullDesc', 'projectKeywords'];

            const isKeyEditable   = s === 'initiation';
            const isOtherEditable = s === 'initiation' || s === 'formation';

            keyFields.forEach(id => this.setEditable(id, isKeyEditable));
            otherFields.forEach(id => this.setEditable(id, isOtherEditable));
        },

        setEditable(id, editable) {
            const el = document.getElementById(id);
            if (!el) return;
            el.contentEditable = editable ? 'true' : 'false';
            el.style.cursor = editable ? 'text' : 'default';
        },

        // ============================================
        // ВЕРИФИКАЦИЯ
        // ============================================
        async loadVerification() {
            try {
                const res = await fetch(
                    `/api/v1/projects/verification.php?project_id=${this.projectId}`
                );
                const data = await res.json();
                if (!data.success) return;

                const v = data.verification || {};
                const map = {
                    verifyPlatform:       'platform',
                    verifyProjectTutor:   'project_tutor',
                    verifyDirectionTutor: 'direction_tutor',
                    verifyTCHead:         'tc_head'
                };

                Object.entries(map).forEach(([id, key]) => {
                    const cb = document.getElementById(id);
                    if (!cb) return;
                    cb.checked = !!v[key];
                    cb.disabled = !this.canVerify(key);
                    cb.onchange = () => this.onVerifyChange(key, cb.checked);
                });
            } catch (err) {
                console.error('Verification load error:', err);
            }
        },

        canVerify(role) {
            // TODO: заменить на реальную проверку ролей
            // Пока: разрешаем всем авторизованным
            const roles = this.currentUser?.roles || [];
            if (role === 'platform') return false; // только система
            return roles.includes(role) || roles.length === 0;
        },

        async onVerifyChange(role, checked) {
            try {
                await fetch('/api/v1/projects/verify.php', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        project_id: this.projectId,
                        role,
                        checked,
                        user_id: this.getUserId()
                    })
                });
                // Пересчитываем кнопки статусов
                this.renderStatusButtons();
            } catch (err) {
                console.error('Verify error:', err);
            }
        },

        // ============================================
        // КАЛЕНДАРЬ (sub_events + calendar_entries)
        // ============================================
        async loadCalendar() {
            try {
                const res = await fetch(
                    `/api/v1/projects/calendar.php?project_id=${this.projectId}`
                );
                const data = await res.json();
                if (!data.success) return;

                this.calendarData = data.events || [];
                this.renderCalendar();
            } catch (err) {
                console.error('Calendar load error:', err);
            }
        },

        renderCalendar() {
            const box = document.getElementById('projectCalendar');
            if (!box) return;

            if (!this.calendarData.length) {
                box.innerHTML = '<div class="calendar-placeholder">Календарные записи отсутствуют</div>';
                return;
            }

            box.innerHTML = this.calendarData.map(ev => {
                const d = new Date(ev.event_date);
                return `
                    <div class="calendar-entry">
                        <div class="entry-date-time">
                            <span class="entry-date">${this.formatDate(d)}</span>
                            <span class="entry-time">${ev.start_time || ''}${ev.end_time ? '-' + ev.end_time : ''}</span>
                        </div>
                        <div class="entry-day">${this.weekDay(d)}</div>
                        <div class="entry-text">${this.escape(ev.title)}</div>
                    </div>`;
            }).join('');
        },

        // ============================================
        // РЕСУРСЫ (4 колонки)
        // ============================================
        async loadResources() {
            try {
                const res = await fetch(
                    `/api/v1/projects/resources.php?project_id=${this.projectId}`
                );
                const data = await res.json();
                if (!data.success) return;

                this.renderResourceColumn('functionsColumn', data.functions || [], 'function');
                this.renderResourceColumn('materialsColumn', data.materials || [], 'material');
                this.renderResourceColumn('locationsColumn', data.locations || [], 'location');

                // Финансы
                document.getElementById('requiredFundsMain').textContent =
                    this.formatMoney(data.required_funds || 0);
                document.getElementById('collectedFundsMain').textContent =
                    this.formatMoney(data.collected_funds || 0);

                // Статьи бюджета
                const fd = document.getElementById('financeDetails');
                if (fd) {
                    fd.innerHTML = (data.finance_items || []).map(f => `
                        <div class="finance-detail-item">
                            <span class="finance-detail-label">${this.escape(f.name)}</span>
                            <span class="finance-detail-value">${this.formatMoney(f.amount)}</span>
                        </div>`).join('');
                }

                // Поддержавшие
                const sup = document.getElementById('supportersList');
                if (sup) {
                    sup.innerHTML = (data.supporters || []).map(s => `
                        <div class="supporter-item">
                            <div class="supporter-icon">${this.escape((s.name || '?')[0])}</div>
                            <div>${this.escape(s.name)}</div>
                            <div class="supporter-role">${this.escape(s.role || '')}</div>
                        </div>`).join('')
                        || '<span style="color:#666;font-size:11px;">Пока никто</span>';
                }

                // Целевое финансирование
                const fin = document.getElementById('financingList');
                if (fin) {
                    fin.innerHTML = (data.financing || []).map(f => `
                        <div class="financing-item">
                            <div class="financing-source">${this.escape(f.source)}</div>
                            <div class="financing-amount">${this.formatMoney(f.amount)}</div>
                            <div class="financing-actions">
                                <button title="Принять">✓</button>
                                <button title="Отклонить">×</button>
                            </div>
                            <div class="financing-purpose">${this.escape(f.purpose || '')}</div>
                        </div>`).join('')
                        || '<div style="color:#666;font-size:11px;">Нет данных</div>';
                }
            } catch (err) {
                console.error('Resources load error:', err);
            }
        },

        renderResourceColumn(containerId, items, type) {
            const c = document.getElementById(containerId);
            if (!c) return;

            if (!items || !items.length) {
                c.innerHTML = `<div class="column-empty">Не указаны</div>`;
                return;
            }

            const action = type === 'function' ? 'Предложить себя' : 'Предложить';

            c.innerHTML = items.map(i => {
                const level = i.level || 1;
                const dots = [1, 2, 3].map(n =>
                    `<span class="item-dot ${n <= level ? '' : 'empty'}"></span>`
                ).join('');

                const roleClass = i.is_actor ? 'actor' : 'staff';
                const roleIcon = `<span class="item-role-icon ${roleClass}">R</span>`;

                const address = (type === 'location' && i.address)
                    ? `<span class="location-address">${this.escape(i.address)}</span>`
                    : '';

                return `
                    <div class="column-item">
                        <span class="item-name">${this.escape(i.name)}${i.quantity ? ` (${i.quantity})` : ''}</span>
                        ${type === 'function' ? `<span class="item-dots">${dots}</span>` : ''}
                        ${roleIcon}
                        ${address}
                        <span class="item-action" data-resource-type="${type}" data-id="${i.id}">${action}</span>
                    </div>`;
            }).join('');
        },

        // ============================================
        // МЕДИАКОНТЕНТ
        // ============================================
        async loadMedia() {
            try {
                const res = await fetch(
                    `/api/v1/projects/media.php?project_id=${this.projectId}`
                );
                const data = await res.json();

                this.mediaData = data.success ? (data.categories || {}) : {};
                this.mediaData.loaded = true;
                this.renderMediaGrid();
            } catch (err) {
                console.error('Media load error:', err);
                this.mediaData = { loaded: true };
                this.renderMediaGrid();
            }
        },

        renderMediaGrid() {
            const grid = document.getElementById('mediaGrid');
            if (!grid) return;

            const titleEl = document.getElementById('mediaProjectTitle');
            if (titleEl) {
                titleEl.textContent =
                    this.project?.full_title || this.project?.title || '';
            }

            grid.innerHTML = MEDIA_CATEGORIES.map(cat => {
                const items = this.mediaData[cat.key] || [];
                const disabled = cat.disabled;
                const addDisabled = disabled ? 'disabled' : '';

                const previews = items.map((item, idx) => `
                    <div class="media-preview-item" data-cat="${cat.key}" data-idx="${idx}">
                        ${item.type === 'image'
                            ? `<img src="${item.url}" alt="">`
                            : item.type === 'video'
                                ? `<video src="${item.url}"></video>`
                                : `<span class="media-icon">♪</span>`}
                        <button class="media-delete" data-cat="${cat.key}" data-id="${item.id}">×</button>
                    </div>`).join('');

                const nav = items.length > 1
                    ? `<div class="media-tile-nav"><button data-dir="-1">‹</button><button data-dir="1">›</button></div>`
                    : '';

                return `
                    <div class="media-tile ${disabled ? 'disabled' : ''}">
                        <div class="media-tile-header">
                            <span class="media-tile-title">${cat.title}</span>
                            <button class="media-tile-add ${addDisabled}"
                                    data-cat="${cat.key}"
                                    data-required="${cat.required ? 1 : 0}"
                                    ${addDisabled}>+</button>
                        </div>
                        <div class="media-tile-preview">${previews}</div>
                        ${nav}
                    </div>`;
            }).join('');

            this.setupMediaHandlers();
        },

        setupMediaHandlers() {
            document.querySelectorAll('.media-tile-add:not(.disabled)').forEach(btn => {
                btn.onclick = () => {
                    const input = document.createElement('input');
                    input.type = 'file';
                    input.accept = 'image/*,video/*,audio/*';
                    input.multiple = true;
                    input.onchange = () => this.uploadMedia(btn.dataset.cat, input.files);
                    input.click();
                };
            });

            document.querySelectorAll('.media-delete').forEach(btn => {
                btn.onclick = (e) => {
                    e.stopPropagation();
                    this.deleteMedia(btn.dataset.id);
                };
            });
        },

        async uploadMedia(category, files) {
            if (!files || !files.length) return;

            const fd = new FormData();
            fd.append('project_id', this.projectId);
            fd.append('category', category);
            fd.append('user_id', this.getUserId());
            for (const f of files) fd.append('files[]', f);

            try {
                const res = await fetch('/api/v1/projects/media-upload.php', {
                    method: 'POST',
                    headers: { 'Authorization': 'Bearer ' + this.getAuthToken() },
                    body: fd
                });
                const data = await res.json();
                if (!data.success) throw new Error(data.message);
                this.showNotification('Файлы загружены', 'success');
                await this.loadMedia();
            } catch (err) {
                console.error('Upload error:', err);
                this.showError('Ошибка загрузки файлов');
            }
        },

        async deleteMedia(id) {
            if (!confirm('Удалить файл?')) return;
            try {
                await fetch('/api/v1/projects/media-delete.php', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        id: parseInt(id, 10),
                        user_id: this.getUserId()
                    })
                });
                await this.loadMedia();
            } catch (err) {
                console.error('Delete media error:', err);
            }
        },

        // ============================================
        // РАБОЧЕЕ ПОЛЕ
        // ============================================
        async loadBoard() {
            try {
                const res = await fetch(
                    `/api/v1/projects/board.php?project_id=${this.projectId}`
                );
                const data = await res.json();
                this.boardData = data.success ? data : null;
            } catch (err) {
                console.error('Board load error:', err);
                this.boardData = null;
            }
            this.renderWorkspace();
        },

        renderWorkspace() {
            const b = this.boardData;
            if (!b) return;

            // === Участники ===
            const pBox = document.getElementById('workspaceParticipants');
            if (pBox) {
                pBox.innerHTML = (b.participants || []).map(x => `
                    <div class="participant-chip">
                        <div class="p-icon">${this.escape((x.name || '?')[0])}</div>
                        <div class="p-name">${this.escape(x.name)}</div>
                        <div class="p-role">${this.escape(x.role || '')}</div>
                    </div>`).join('')
                    + `<button class="leave-project-btn" id="leaveProjectBtn">Покинуть проект</button>`;
            }

            // === Группы ===
            const gBox = document.getElementById('groupParticipants');
            const gTabs = document.getElementById('groupTabs');
            if (gBox && b.groups && b.groups.length) {
                const renderGroup = (groupId) => {
                    gBox.innerHTML = `<div class="group-participant" style="grid-column:1/-1;text-align:center;color:#A8E40A;">Группа #${groupId}</div>`;
                };
                renderGroup(b.groups[0].id);

                if (gTabs) {
                    gTabs.innerHTML = b.groups.map((g, i) =>
                        `<button class="group-tab ${i === 0 ? 'active' : ''}" data-group="${g.id}">${this.escape(g.name)}</button>`
                    ).join('');
                    gTabs.querySelectorAll('.group-tab').forEach(tab => {
                        tab.onclick = () => {
                            gTabs.querySelectorAll('.group-tab').forEach(x => x.classList.remove('active'));
                            tab.classList.add('active');
                            renderGroup(tab.dataset.group);
                        };
                    });
                }
            }

            // === Задачи по статусам ===
            const taskMap = {
                planned:     'tasksPlanned',
                in_progress: 'tasksInProgress',
                paused:      'tasksPaused',
                done:        'tasksDone'
            };
            Object.entries(taskMap).forEach(([key, id]) => {
                const col = document.getElementById(id);
                if (!col) return;
                const items = (b.tasks && b.tasks[key]) || [];
                col.innerHTML = items.map(t => `
                    <div class="task-card" draggable="true">
                        <div class="task-card-title">${this.escape(t.title)}</div>
                        ${t.time ? `<div class="task-card-time">${this.escape(t.time)}</div>` : ''}
                    </div>`).join('')
                    || '<div style="color:#666;font-size:10px;text-align:center;padding:10px 0;">Пусто</div>';
            });

            // === Материальные ресурсы ===
            const matBox = document.getElementById('instrumentsChips');
            if (matBox) {
                const grouped = {};
                (b.materials || []).forEach(m => {
                    const cat = m.category || 'Прочее';
                    (grouped[cat] = grouped[cat] || []).push(m);
                });
                matBox.innerHTML = Object.entries(grouped).map(([cat, items]) => `
                    <div class="resource-subtitle">${this.escape(cat)}</div>
                    <div class="resource-chips">
                        ${items.map(i => `<span class="resource-chip">${this.escape(i.name)}</span>`).join('')}
                    </div>`).join('')
                    || '<span style="color:#666;font-size:10px;">Нет</span>';
            }

            // === Локации ===
            const locBox = document.getElementById('scenesChips');
            if (locBox) {
                locBox.innerHTML = (b.locations || []).map(l =>
                    `<span class="resource-chip">${this.escape(l.name)}</span>`
                ).join('') || '<span style="color:#666;font-size:10px;">Нет</span>';
            }

            // === Финансы ===
            const finBox = document.getElementById('clothesFinance');
            if (finBox && b.finance) {
                finBox.innerHTML = `
                    <div class="finance-chip">
                        <span>Собрано</span>
                        <span class="finance-chip-value">${this.formatMoney(b.finance.collected_amount || 0)}</span>
                    </div>
                    <div class="finance-chip">
                        <span>Цель</span>
                        <span class="finance-chip-value">${this.formatMoney(b.finance.target_amount || 0)}</span>
                    </div>
                    <div class="finance-chip">
                        <span>Донатеров</span>
                        <span class="finance-chip-value">${b.finance.donor_count || 0}</span>
                    </div>`;
            }

            // === Документы ===
            this.renderDocuments();

            // === Беседы ===
            this.setupConversationHandlers();
        },

        renderDocuments() {
            const c = document.getElementById('documentsGrid');
            if (!c) return;

            c.innerHTML = DOCUMENTS.map(d => `
                <div class="document-item" data-doc="${this.escape(d.name)}">
                    <div class="doc-icon">${d.icon}</div>
                    <div class="doc-name">${this.escape(d.name)}</div>
                </div>`).join('');

            c.querySelectorAll('.document-item').forEach(item => {
                item.onclick = () => {
                    this.showNotification(`Документ «${item.dataset.doc}» — в разработке`, 'info');
                };
            });
        },

        setupConversationHandlers() {
            document.querySelectorAll('.conversation-tab').forEach(tab => {
                tab.onclick = () => {
                    document.querySelectorAll('.conversation-tab')
                        .forEach(x => x.classList.remove('active'));
                    tab.classList.add('active');

                    const box = document.getElementById('conversationMessages');
                    if (box) {
                        box.innerHTML = '<div class="conv-empty">Сообщений пока нет</div>';
                    }
                };
            });

            const input = document.getElementById('conversationInput');
            if (input) {
                input.onkeypress = (e) => {
                    if (e.key === 'Enter' && input.value.trim()) {
                        // TODO: POST /api/v1/projects/conversation-send.php
                        input.value = '';
                    }
                };
            }
        },

        // ============================================
        // ОБЩИЕ ОБРАБОТЧИКИ
        // ============================================
        setupCommonHandlers() {
            // === Удаление проекта ===
            const delBtn = document.getElementById('deleteProjectBtn');
            if (delBtn) {
                delBtn.onclick = () => {
                    const modal = document.getElementById('deleteConfirmModal');
                    if (modal) modal.style.display = 'flex';
                };
            }

            const cancelDel = document.getElementById('cancelDelete');
            if (cancelDel) {
                cancelDel.onclick = () => {
                    document.getElementById('deleteConfirmModal').style.display = 'none';
                };
            }

            const confirmDel = document.getElementById('confirmDelete');
            if (confirmDel) {
                confirmDel.onclick = async () => {
                    try {
                        await fetch('/api/v1/projects/update-status.php', {
                            method: 'POST',
                            headers: { 'Content-Type': 'application/json' },
                            body: JSON.stringify({
                                project_id: this.projectId,
                                status: 'deleted',
                                user_id: this.getUserId()
                            })
                        });
                        window.location.href = '/pages/Projects.html';
                    } catch (err) {
                        console.error(err);
                    }
                };
            }

            // === Календарь: добавление ===
            const addCal = document.getElementById('addCalendarEntry');
            if (addCal) {
                addCal.onclick = () => {
                    const modal = document.getElementById('calendarEntryModal');
                    if (modal) modal.style.display = 'flex';
                };
            }

            const cancelCal = document.getElementById('cancelCalendarEntry');
            if (cancelCal) {
                cancelCal.onclick = () => {
                    document.getElementById('calendarEntryModal').style.display = 'none';
                };
            }

            const calForm = document.getElementById('calendarEntryForm');
            if (calForm) {
                calForm.onsubmit = async (e) => {
                    e.preventDefault();
                    const payload = {
                        project_id: this.projectId,
                        user_id: this.getUserId(),
                        date: document.getElementById('entryDate').value,
                        start_time: document.getElementById('entryTime').value,
                        end_time: document.getElementById('entryEndTime').value,
                        title: document.getElementById('entryText').value
                    };
                    try {
                        const res = await fetch('/api/v1/projects/calendar-add.php', {
                            method: 'POST',
                            headers: { 'Content-Type': 'application/json' },
                            body: JSON.stringify(payload)
                        });
                        const data = await res.json();
                        if (data.success) {
                            this.showNotification('Подсобытие добавлено', 'success');
                            document.getElementById('calendarEntryModal').style.display = 'none';
                            calForm.reset();
                            await this.loadCalendar();
                        }
                    } catch (err) {
                        console.error(err);
                    }
                };
            }

            // === Поддержка проекта ===
            const supportBtn = document.getElementById('supportProjectMainBtn');
            if (supportBtn) {
                supportBtn.onclick = () => {
                    const modal = document.getElementById('supportForm');
                    if (modal) modal.style.display = 'flex';
                    document.getElementById('donationProjectName').value =
                        this.project?.title || '';
                    document.getElementById('donationPurpose').value =
                        `Добровольные пожертвования для проекта «${this.project?.title || ''}»`;
                };
            }

            const closeSup = document.getElementById('closeSupportForm');
            if (closeSup) {
                closeSup.onclick = () => {
                    document.getElementById('supportForm').style.display = 'none';
                };
            }

            const donForm = document.getElementById('donationForm');
            if (donForm) {
                donForm.onsubmit = (e) => {
                    e.preventDefault();
                    this.showNotification('Спасибо за поддержку!', 'success');
                    document.getElementById('supportForm').style.display = 'none';
                };
            }

            // === Грант ===
            const grantBtn = document.getElementById('grantBtn');
            if (grantBtn) {
                grantBtn.onclick = () => {
                    this.showNotification('Подача на грант — в разработке', 'info');
                };
            }

            // === Покинуть проект ===
            document.body.addEventListener('click', (e) => {
                if (e.target && e.target.id === 'leaveProjectBtn') {
                    if (confirm('Покинуть проект?')) {
                        this.showNotification('Функция в разработке', 'info');
                    }
                }
            });
        },

        setupModals() {
            document.querySelectorAll('.modal-overlay').forEach(m => {
                m.addEventListener('click', (e) => {
                    if (e.target === m) m.style.display = 'none';
                });
            });
        },

        // ============================================
        // УТИЛИТЫ
        // ============================================
        formatDate(d) {
            const dd = String(d.getDate()).padStart(2, '0');
            const mm = String(d.getMonth() + 1).padStart(2, '0');
            return `${dd}.${mm}.${d.getFullYear()}`;
        },

        weekDay(d) {
            return ['Вс','Пн','Вт','Ср','Чт','Пт','Сб'][d.getDay()];
        },

        formatMoney(v) {
            return Number(v || 0).toLocaleString('ru-RU') + ' ₽';
        },

        escape(t) {
            if (t === null || t === undefined) return '';
            const d = document.createElement('div');
            d.textContent = String(t);
            return d.innerHTML;
        },

        showNotification(msg, type = 'info') {
            const n = document.getElementById('notification');
            if (!n) { alert(msg); return; }
            n.textContent = msg;
            n.className = `notification ${type} show`;
            setTimeout(() => n.classList.remove('show'), 3000);
        },

        showError(msg) {
            console.error(msg);
            this.showNotification(msg, 'error');
        }
    };

    window.ProjectMainPage = ProjectMainPage;

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', () => ProjectMainPage.init());
    } else {
        ProjectMainPage.init();
    }
})();