// TaskService.js
console.log("✅ TaskService загружен");

const TaskService = (function() {
    let tasks = [];
    
    function init() {
        console.log("TaskService инициализирован");
        loadTasks();
    }
    
    function loadTasks() {
        // Заглушка - потом заменится на реальные данные
        tasks = [];
    }
    
    function getTasks() {
        return tasks;
    }
    
    function addTask(task) {
        tasks.push(task);
    }
    
    return {
        init: init,
        getTasks: getTasks,
        addTask: addTask
    };
})();

window.TaskService = TaskService;
