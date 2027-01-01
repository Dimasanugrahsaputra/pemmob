<?php

namespace Tests\Feature;

use App\Filament\Resources\Kegiatans\Pages\ManageKegiatans;
use App\Filament\Widgets\ArusKas;
use App\Filament\Widgets\PengeluaranKategori;
use App\Filament\Widgets\StatistikHarian;
use App\Models\Admin;
use App\Models\Kegiatan;
use Carbon\CarbonImmutable;
use Filament\Facades\Filament;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Livewire\Livewire;
use ReflectionMethod;
use Tests\TestCase;

class DashboardTest extends TestCase
{
    private bool $transaksi = false;
    private CarbonImmutable $hari;
    private int $aktifAwal;
    private int $userA;
    private int $userB;
    private int $kategoriA;
    private int $kategoriB;
    private string $prefix;
    private Kegiatan $masuk;
    private Kegiatan $keluar;
    private Kegiatan $lama;
    private Kegiatan $sangatLama;

    protected function setUp(): void
    {
        parent::setUp();
        // Domain tables dikelola Alembic. Jangan memakai RefreshDatabase/migrate:fresh.
        $this->assertSame('mysql', DB::connection()->getDriverName());
        $this->assertSame('mysql', config('database.connections.mysql.host'));
        $this->assertTrue(Schema::hasTable('users') && Schema::hasTable('kategori') && Schema::hasTable('kegiatan') && Schema::hasTable('admins'));
        DB::beginTransaction();
        $this->transaksi = true;

        // Bekukan tanggal jauh setelah data demo; tidak mengubah jam server.
        $this->hari = CarbonImmutable::now(config('app.timezone'))->addYears(2)->startOfDay();
        CarbonImmutable::setTestNow($this->hari->addHours(12));
        $this->prefix = 'Uji12-' . bin2hex(random_bytes(5));
        $this->aktifAwal = DB::table('users')->where('aktif', true)->count();
        $admin = Admin::create(['name'=>'Admin Uji', 'email'=>$this->prefix . '@example.test', 'password'=>Hash::make(bin2hex(random_bytes(16)))]);
        $this->actingAs($admin, 'web');
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $this->userA = $this->buatUser('A', true);
        $this->userB = $this->buatUser('B', false);
        $this->kategoriA = $this->buatKategori('A');
        $this->kategoriB = $this->buatKategori('B');
        $this->masuk = $this->buatKegiatan($this->userA, null, 'pemasukan', 50000, 0, true);
        $this->keluar = $this->buatKegiatan($this->userA, $this->kategoriA, 'pengeluaran', 15000, 0, false);
        $this->lama = $this->buatKegiatan($this->userB, $this->kategoriB, 'pengeluaran', 20000, 8, true);
        $this->sangatLama = $this->buatKegiatan($this->userB, $this->kategoriA, 'pengeluaran', 30000, 40, true);
    }

    protected function tearDown(): void
    {
        CarbonImmutable::setTestNow();
        if ($this->transaksi) {
            DB::rollBack();
        }
        parent::tearDown();
    }

    private function buatUser(string $akhiran, bool $aktif): int
    {
        return DB::table('users')->insertGetId([
            'nama' => $this->prefix . $akhiran,
            'email' => $this->prefix . $akhiran . '@example.test',
            'password_hash' => Hash::make(bin2hex(random_bytes(16))),
            'target_harian' => 20000, 'aktif' => $aktif,
            'created_at' => $this->hari->addHour(),
        ]);
    }

    private function buatKategori(string $akhiran): int
    {
        return DB::table('kategori')->insertGetId(['nama' => $this->prefix . $akhiran, 'urutan' => 99, 'aktif' => true]);
    }

    private function buatKegiatan(int $user, ?int $kategori, string $tipe, int $nominal, int $offset, bool $selesai): Kegiatan
    {
        $id = DB::table('kegiatan')->insertGetId([
            'user_id' => $user, 'kategori_id' => $kategori, 'judul' => $this->prefix . '-' . $tipe . '-' . $offset,
            'tipe' => $tipe, 'nominal' => $nominal, 'tanggal' => $this->hari->subDays($offset)->toDateString(), 'selesai' => $selesai,
        ]);
        return Kegiatan::findOrFail($id);
    }

    private function dataWidget(object $widget, string $method): array
    {
        return (new ReflectionMethod($widget, $method))->invoke($widget);
    }

    public function test_statistik_harian_dan_sparkline(): void
    {
        $widget = Livewire::withoutLazyLoading()->test(StatistikHarian::class)
            ->assertSee('Pengguna aktif')->assertSee('Kegiatan hari ini')
            ->assertSee('Rp 50.000')->assertSee('Rp 15.000');
        $stats = $this->dataWidget($widget->instance(), 'getStats');
        $this->assertCount(4, $stats);
        $this->assertEquals($this->aktifAwal + 1, $stats[0]->getValue());
        $this->assertEquals('2 pendaftar hari ini', $stats[0]->getDescription());
        $this->assertEquals(2, $stats[1]->getValue());
        $this->assertEquals('1 kegiatan selesai', $stats[1]->getDescription());
        $this->assertEquals([0, 0, 0, 0, 0, 0, 2], $stats[1]->getChart());
    }

    public function test_donat_filter_tiga_rentang(): void
    {
        $widget = Livewire::withoutLazyLoading()->test(PengeluaranKategori::class)->assertSee('Pengeluaran per kategori');
        foreach (['7'=>15000, '30'=>35000, '365'=>65000] as $filter => $expected) {
            $widget->set('filter', (string) $filter)->assertSet('filter', (string) $filter);
            $data = $this->dataWidget($widget->instance(), 'getData');
            $this->assertSame($expected, array_sum($data['datasets'][0]['data']));
        }
    }

    public function test_arus_kas_empat_belas_hari_dan_nol(): void
    {
        $widget = Livewire::withoutLazyLoading()->test(ArusKas::class)->assertSee('Arus kas 14 hari terakhir');
        $data = $this->dataWidget($widget->instance(), 'getData');
        $this->assertCount(14, $data['labels']);
        $masuk = array_fill(0, 14, 0);
        $keluar = array_fill(0, 14, 0);
        $masuk[13] = 50000;
        $keluar[13] = 15000;
        $keluar[5] = 20000;
        $this->assertSame($masuk, $data['datasets'][0]['data']);
        $this->assertSame($keluar, $data['datasets'][1]['data']);
    }

    public function test_filter_kategori(): void
    {
        Livewire::test(ManageKegiatans::class)->searchTable($this->prefix)
            ->assertCanSeeTableRecords([$this->masuk, $this->keluar, $this->lama, $this->sangatLama])
            ->filterTable('kategori_id', $this->kategoriA)
            ->assertCanSeeTableRecords([$this->keluar, $this->sangatLama])
            ->assertCanNotSeeTableRecords([$this->masuk, $this->lama]);
    }

    public function test_filter_pengguna(): void
    {
        Livewire::test(ManageKegiatans::class)->searchTable($this->prefix)
            ->filterTable('user_id', $this->userA)
            ->assertCanSeeTableRecords([$this->masuk, $this->keluar])
            ->assertCanNotSeeTableRecords([$this->lama, $this->sangatLama]);
    }

    public function test_filter_rentang_tanggal_dan_indikator(): void
    {
        Livewire::test(ManageKegiatans::class)->searchTable($this->prefix)
            ->filterTable('rentang_tanggal', [
                'dari' => $this->hari->subDays(6)->toDateString(),
                'sampai' => $this->hari->toDateString(),
            ])
            ->assertCanSeeTableRecords([$this->masuk, $this->keluar])
            ->assertCanNotSeeTableRecords([$this->lama, $this->sangatLama])
            ->assertSee('Dari: ' . $this->hari->subDays(6)->format('d/m/Y'))
            ->assertSee('Sampai: ' . $this->hari->format('d/m/Y'));
    }
}
