<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
class Pengguna extends Model
{
    protected $table = 'users';
    protected $fillable = ['nama', 'target_harian', 'aktif'];
    protected $hidden = ['password_hash'];
    const UPDATED_AT = null;
    protected function casts(): array { return ['aktif'=>'boolean', 'target_harian'=>'integer']; }
    public function kegiatan(): HasMany { return $this->hasMany(Kegiatan::class, 'user_id'); }
}
