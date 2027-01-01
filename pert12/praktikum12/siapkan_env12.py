from pathlib import Path
import base64, secrets
p = Path('.env')
if not p.exists():
    env = dict(MYSQL_ROOT_PASSWORD=secrets.token_hex(24), MYSQL_DATABASE='tabungku', MYSQL_USER='tabungku', MYSQL_PASSWORD=secrets.token_hex(24), JWT_SECRET=secrets.token_hex(32), ACCESS_TOKEN_MENIT='15', REFRESH_TOKEN_HARI='7', ADMIN_APP_KEY='base64:'+base64.b64encode(secrets.token_bytes(32)).decode(), ADMIN_EMAIL='admin@tabungku.test', ADMIN_PASSWORD=secrets.token_hex(12))
    p.write_text(''.join(f'{k}={v}\n' for k,v in env.items()), encoding='utf-8')
else:
    env = dict(line.split('=',1) for line in p.read_text().splitlines() if '=' in line and not line.startswith('#'))
    required = ['MYSQL_ROOT_PASSWORD','MYSQL_DATABASE','MYSQL_USER','MYSQL_PASSWORD','JWT_SECRET','ADMIN_APP_KEY','ADMIN_EMAIL','ADMIN_PASSWORD']
    if any(not env.get(k) or 'CHANGE_ME' in env[k] or env[k]=='base64:...' for k in required):
        raise SystemExit('STOP: .env lama belum lengkap; jangan menimpa password database yang sudah digunakan.')
print('Login admin lokal:', env['ADMIN_EMAIL'])
print('Password admin lokal:', env['ADMIN_PASSWORD'])
print('Jangan unggah .env atau hasil password ini.')
