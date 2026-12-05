// public/js/pages/ProjectsPage.js
(function() {
    'use strict';

    class ProjectsPage {
        constructor() {
            this.api = window.apiService;
            this.projects = [];
        }

        async init() {
            console.log('📋 Инициализация страницы проектов');
            await this.loadProjects();
            this.setupEventListeners();
        }

        async loadProjects() {
            try {
                const response = await this.api.get('/api/projects');
                if (response.success) {
                    this.projects = response.data;
                    this.renderProjects();
                }
            } catch (error) {
                console.error('Ошибка загрузки проектов:', error);
            }
        }

        renderProjects() {
            const container = document.getElementById('projectsList');
            if (!container) return;

            container.innerHTML = this.projects.map(project => `
                <div class="project-item" data-project-id="${project.id}">
                    <span class="project-name">${project.title}</span>
                </div>
            `).join('');

            this.attachProjectClickHandlers();
        }

        attachProjectClickHandlers() {
            document.querySelectorAll('.project-item').forEach(item => {
                item.addEventListener('click', () => {
                    const projectId = item.dataset.projectId;
                    const project = this.projects.find(p => p.id == projectId);
                    
                    if (project && window.CommunicationsService) {
                        window.CommunicationsService.setSelectedItem(
                            projectId,
                            project.title,
                            { author_id: project.author_id }
                        );
                    }
                });
            });
        }

        setupEventListeners() {
            // Поиск
            const searchInput = document.getElementById('projectNameSearch');
            const searchBtn = document.getElementById('searchButton');
            
            if (searchBtn && searchInput) {
                searchBtn.addEventListener('click', () => this.filterProjects(searchInput.value));
                searchInput.addEventListener('keyup', (e) => {
                    if (e.key === 'Enter') this.filterProjects(searchInput.value);
                });
            }
        }

        filterProjects(query) {
            if (!query) {
                this.renderProjects();
                return;
            }
            
            const filtered = this.projects.filter(p => 
                p.title.toLowerCase().includes(query.toLowerCase())
            );
            
            const container = document.getElementById('projectsList');
            if (container) {
                container.innerHTML = filtered.map(project => `
                    <div class="project-item" data-project-id="${project.id}">
                        <span class="project-name">${project.title}</span>
                    </div>
                `).join('');
                
                this.attachProjectClickHandlers();
            }
        }
    }

    // Инициализируем страницу если мы на ней
    if (window.location.pathname.includes('Projects.html')) {
        window.projectsPage = new ProjectsPage();
        
        // Ждем загрузки основных модулей
        document.addEventListener('DOMContentLoaded', () => {
            setTimeout(() => {
                if (window.apiService) {
                    window.projectsPage.init();
                }
            }, 500);
        });
    }
})();