<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use App\Models\Pengguna;
use Carbon\CarbonImmutable;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class StatistikHarian extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    protected function getStats(): array
    {
        $hari = CarbonImmutable::today(config('app.timezone'));
        $tanggal = $hari->toDateString();
        $kegiatan = Kegiatan::query()->where('tanggal', $tanggal);
        $jumlah = (clone $kegiatan)->count();
        $selesai = (clone $kegiatan)->where('selesai', true)->count();
        $pemasukan = (int) (clone $kegiatan)->where('tipe', 'pemasukan')->sum('nominal');
        $pengeluaran = (int) (clone $kegiatan)->where('tipe', 'pengeluaran')->sum('nominal');
        $aktif = Pengguna::query()->where('aktif', true)->count();
        $pendaftar = Pengguna::query()->where('created_at', '>=', $hari->startOfDay())
            ->where('created_at', '<', $hari->addDay()->startOfDay())->count();
        $perHari = Kegiatan::query()
            ->whereBetween('tanggal', [$hari->subDays(6)->toDateString(), $tanggal])
            ->selectRaw('tanggal, COUNT(*) AS jumlah')->groupBy('tanggal')
            ->toBase()->pluck('jumlah', 'tanggal');
        $sparkline = [];
        for ($i = 6; $i >= 0; $i--) {
            $sparkline[] = (int) $perHari->get($hari->subDays($i)->toDateString(), 0);
        }

        return [
            Stat::make('Pengguna aktif', $aktif)->description($pendaftar . ' pendaftar hari ini')->color('primary'),
            Stat::make('Kegiatan hari ini', $jumlah)->description($selesai . ' kegiatan selesai')->chart($sparkline)->color('primary'),
            Stat::make('Pemasukan hari ini', self::rupiah($pemasukan))->color('success'),
            Stat::make('Pengeluaran hari ini', self::rupiah($pengeluaran))->color('danger'),
        ];
    }

    private static function rupiah(int $nominal): string
    {
        return 'Rp ' . number_format($nominal, 0, ',', '.');
    }
}
