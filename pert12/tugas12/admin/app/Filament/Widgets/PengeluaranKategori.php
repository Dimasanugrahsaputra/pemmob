<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use Carbon\CarbonImmutable;
use Filament\Widgets\ChartWidget;

class PengeluaranKategori extends ChartWidget
{
    protected static ?int $sort = 2;
    protected ?string $heading = 'Pengeluaran per kategori';
    public ?string $filter = '7';

    protected function getFilters(): ?array
    {
        return ['7' => '7 hari', '30' => '30 hari', '365' => '1 tahun'];
    }

    protected function getData(): array
    {
        $hari = CarbonImmutable::today(config('app.timezone'));
        // Rentang inklusif hari ini; nilai dari klien dibatasi oleh match.
        $awal = match ($this->filter) {
            '30' => $hari->subDays(29),
            '365' => $hari->subYearNoOverflow()->addDay(),
            default => $hari->subDays(6),
        };
        $hasil = Kegiatan::query()->join('kategori', 'kategori.id', '=', 'kegiatan.kategori_id')
            ->where('kegiatan.tipe', 'pengeluaran')
            ->whereBetween('kegiatan.tanggal', [$awal->toDateString(), $hari->toDateString()])
            ->selectRaw('kategori.id, kategori.nama, SUM(kegiatan.nominal) AS total')
            ->groupBy('kategori.id', 'kategori.nama')->orderBy('kategori.nama')->toBase()->get();
        $palet = ['#0d9488', '#3b82f6', '#8b5cf6', '#eab308', '#ef4444', '#64748b', '#ec4899', '#f97316'];
        return [
            'labels' => $hasil->pluck('nama')->all(),
            'datasets' => [[
                'label' => 'Pengeluaran (Rp)',
                'data' => $hasil->map(fn ($baris) => (int) $baris->total)->all(),
                'backgroundColor' => $hasil->values()->map(fn ($baris, $i) => $palet[$i % count($palet)])->all(),
            ]],
        ];
    }

    protected function getType(): string
    {
        return 'doughnut';
    }
}
