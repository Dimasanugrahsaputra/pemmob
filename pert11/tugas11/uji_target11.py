"""Uji Tugas A terhadap server lokal; akun dummy untuk pengujian HP."""
import json
import urllib.error
import urllib.parse
import urllib.request

BASE = 'http://127.0.0.1:8000'


def request(method, path, *, data=None, token=None, form=False):
    headers = {}
    body = None
    if data is not None:
        if form:
            body = urllib.parse.urlencode(data).encode()
            headers['Content-Type'] = 'application/x-www-form-urlencoded'
        else:
            body = json.dumps(data).encode()
            headers['Content-Type'] = 'application/json'
    if token:
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(BASE + path, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as res:
            return res.status, json.loads(res.read())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read())


def cek(label, actual, expected):
    if actual != expected:
        raise AssertionError(f'{label}: actual={actual!r}, expected={expected!r}')
    print(f'PASS | {label}: {actual}')


def login(nama, email, password):
    code, _ = request('POST', '/auth/register', data={'nama': nama, 'email': email, 'password': password})
    if code not in (201, 409):
        raise AssertionError(f'Registrasi {nama}: HTTP {code}')
    code, data = request('POST', '/auth/login', data={'username': email, 'password': password}, form=True)
    cek(f'Login {nama}', code, 200)
    return data['access_token']


def main():
    cek('Health', request('GET', '/health')[0], 200)
    budi = login('Budi', 'budi@contoh.id', 'rahasia123')
    ani = login('Ani', 'ani@contoh.id', 'rahasia456')
    code, profil_ani = request('GET', '/users/me', token=ani)
    cek('GET profil Ani', code, 200)
    for value in (0, 10_000_000, 75_000):
        code, profil = request('PATCH', '/users/me', token=budi, data={'target_harian': value})
        cek(f'PATCH target {value}', code, 200)
        cek('Nilai target pada respons', profil['target_harian'], value)
    for value in (-1, 10_000_001):
        code, _ = request('PATCH', '/users/me', token=budi, data={'target_harian': value})
        cek(f'Target di luar batas {value}', code, 422)
    code, profil = request('GET', '/users/me', token=budi)
    cek('GET profil Budi', code, 200)
    cek('Target Budi tersimpan', profil['target_harian'], 75_000)
    code, profil = request('GET', '/users/me', token=ani)
    cek('GET profil Ani', code, 200)
    cek('Target Ani tidak berubah', profil['target_harian'], profil_ani['target_harian'])
    code, _ = request('PATCH', '/users/me', data={'target_harian': 10_000})
    cek('PATCH tanpa token', code, 401)
    budi = login('Budi', 'budi@contoh.id', 'rahasia123')
    code, profil = request('GET', '/users/me', token=budi)
    cek('GET setelah login ulang', code, 200)
    cek('Target tetap setelah login ulang', profil['target_harian'], 75_000)
    print('SEMUA PENGUJIAN TARGET LULUS')


if __name__ == '__main__':
    main()
