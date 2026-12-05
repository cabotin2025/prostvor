<?php
// src/Models/Project.php
require_once __DIR__ . '/../../lib/Model.php';

class Project extends Model {
    protected static $table = 'projects';
    protected static $primaryKey = 'project_id';
    
    protected function isFillable($key) {
        $fillable = [
            'title', 'full_title', 'description', 'commercial_type_id',
            'public_type_id', 'direction_id', 'locality_id', 'author_id',
            'director_id', 'project_tutor_id', 'project_admin_id',
            'direct_tutor_id', 'project_status_id', 'start_date', 'end_date',
            'start_time', 'end_time', 'keywords'
        ];
        return in_array($key, $fillable);
    }
    
    public function getParticipants() {
        $sql = "
            SELECT a.*, ap.role as project_role
            FROM actors a
            JOIN actors_projects ap ON a.actor_id = ap.actor_id
            WHERE ap.project_id = :id AND a.deleted_at IS NULL
        ";
        return $this->db->select($sql, ['id' => $this->project_id]);
    }
    
    public function getTasks() {
        $sql = "
            SELECT t.* 
            FROM tasks t
            JOIN projects_tasks pt ON t.task_id = pt.task_id
            WHERE pt.project_id = :id AND t.deleted_at IS NULL
        ";
        return $this->db->select($sql, ['id' => $this->project_id]);
    }
    
    public function getNeeds() {
        $sql = "
            SELECT n.*, nt.code as need_type
            FROM needs n
            JOIN need_types nt ON n.need_type_id = nt.need_type_id
            WHERE n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project')
              AND n.owner_id = :id
              AND n.deleted_at IS NULL
        ";
        return $this->db->select($sql, ['id' => $this->project_id]);
    }
}
?>