<?php
// src/Models/Actor.php
require_once __DIR__ . '/../../lib/Model.php';

class Actor extends Model {
    protected static $table = 'actors';
    protected static $primaryKey = 'actor_id';
    
    protected function isFillable($key) {
        $fillable = ['nickname', 'actor_type_id', 'color_frame', 'keywords'];
        return in_array($key, $fillable);
    }
    
    public function getDetails() {
        $sql = "SELECT * FROM actor_details WHERE actor_id = :id";
        return $this->db->selectOne($sql, ['id' => $this->actor_id]);
    }
    
    public function getCurrentStatus() {
        $sql = "
            SELECT s.* 
            FROM actor_current_statuses acs
            JOIN actor_statuses s ON acs.actor_status_id = s.actor_status_id
            WHERE acs.actor_id = :id
        ";
        return $this->db->selectOne($sql, ['id' => $this->actor_id]);
    }
    
    public function getProjects() {
        $sql = "
            SELECT p.* 
            FROM projects p
            JOIN actors_projects ap ON p.project_id = ap.project_id
            WHERE ap.actor_id = :id AND p.deleted_at IS NULL
        ";
        return $this->db->select($sql, ['id' => $this->actor_id]);
    }
}
?>