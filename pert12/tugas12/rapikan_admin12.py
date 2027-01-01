from pathlib import Path
import shutil, tempfile
root=Path.cwd()
assert (root/'admin/app/Models/Admin.php').is_file() and (root/'backend/alembic/versions/0003_tabel_kategori.py').is_file(), 'Ekstrak ZIP dahulu'
backup=Path(tempfile.mkdtemp(prefix='praktikum12-admin-',dir=Path.home()))
for name in ['admin/app/Models/User.php','admin/database/factories/UserFactory.php','admin/database/migrations/0001_01_01_000000_create_users_table.php','admin/database/database.sqlite','admin/database/database.sqlite-shm','admin/database/database.sqlite-wal','admin/.env','admin/AGENTS.md','admin/CLAUDE.md']:
    p=root/name
    if p.exists():
        dest=backup/name;dest.parent.mkdir(parents=True,exist_ok=True);shutil.move(str(p),str(dest))
print('Berkas bawaan dipindah ke:',backup)
p=root/'.gitignore'
rules=['.env','admin/vendor/','admin/node_modules/','admin/database/*.sqlite*','admin/storage/logs/','admin/bootstrap/cache/*.php','admin/public/js/filament/','admin/public/css/filament/','admin/public/fonts/filament/']
s=p.read_text(encoding='utf-8') if p.exists() else ''
p.write_text(s.rstrip()+'\n'+'\n'.join(r for r in rules if r not in s.splitlines())+'\n',encoding='utf-8')
