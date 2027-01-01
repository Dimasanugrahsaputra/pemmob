"""Smoke test API via HTTP setelah seed_demo. Tidak membutuhkan pip tambahan."""
import json
from urllib.request import Request, urlopen
from urllib.error import HTTPError
from urllib.parse import urlencode
from datetime import date
from uuid import uuid4

BASE = 'http://127.0.0.1:8000'

def request(method, path, data=None, token=None, form=False, expected=200):
    headers = {'Accept': 'application/json'}
    if token: headers['Authorization'] = 'Bearer ' + token
    body = None
    if data is not None:
        headers['Content-Type'] = 'application/x-www-form-urlencoded' if form else 'application/json'
        body = (urlencode(data) if form else json.dumps(data)).encode()
    try:
        with urlopen(Request(BASE+path, data=body, headers=headers, method=method), timeout=20) as r:
            code, raw = r.status, r.read()
    except HTTPError as r:
        code, raw = r.code, r.read()
    assert code == expected, (method, path, code, raw.decode(errors='replace'))
    print(f'PASS {method} {path.split("?")[0]} HTTP {code}')
    return json.loads(raw) if raw else None

if __name__ == '__main__':
    token = request('POST','/auth/login',{'username':'budi@contoh.id','password':'rahasia123'},form=True)['access_token']
    cats = request('GET','/kategori',token=token)
    assert cats, 'Tidak ada kategori aktif'
    cat = cats[0]
    assert all('id' in c and 'nama' in c for c in cats)
    data = dict(judul='Uji kategori '+uuid4().hex[:8],tanggal=date.today().isoformat(),tipe='pengeluaran',nominal=15000)
    request('POST','/kegiatan',data,token,expected=422)
    request('POST','/kegiatan',{**data,'kategori_id':2147483647},token,expected=422)
    k = request('POST','/kegiatan',{**data,'kategori_id':cat['id']},token,expected=201)
    path = '/kegiatan/'+str(k['id'])
    try:
        assert k['kategori']==cat['nama'] and k['kategori_id']==cat['id']
        assert request('PATCH',path,{'selesai':True},token)['selesai'] is True
        assert request('GET',path,token=token)['kategori']==cat['nama']
        report = request('GET','/laporan/harian?'+urlencode({'tanggal':data['tanggal']}),token=token)
        assert any(row['kategori']==cat['nama'] for row in report['per_kategori'])
    finally:
        request('DELETE',path,token=token,expected=204)
    print('SEMUA SMOKE TEST KATEGORI LULUS')
