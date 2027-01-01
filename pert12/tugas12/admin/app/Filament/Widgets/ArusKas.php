<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use Carbon\CarbonImmutable;
use Filament\Widgets\ChartWidget;

class ArusKas extends ChartWidget
{
    protected static ?int $sort = 3;
    protected ?string $heading = 'Arus kas 14 hari terakhir';

    protected function getData(): array
    {
        $hari = CarbonImmutable::today(config('app.timezone'));
        $hasil = Kegiatan::query()
            ->whereBetween('tanggal', [$hari->subDays(13)->toDateString(), $hari->toDateString()])
            ->whereIn('tipe', ['pemasukan', 'pengeluaran'])
            ->selectRaw('tanggal, tipe, SUM(nominal) AS total')->groupBy('tanggal', 'tipe')
            ->toBase()->get()->groupBy('tanggal');
        $label = $masuk = $keluar = [];
        for ($i = 13; $i >= 0; $i--) {
            $tanggal = $hari->subDays($i);
            $baris = $hasil->get($tanggal->toDateString(), collect())->keyBy('tipe');
            $label[] = $tanggal->format('d/m');
            $masuk[] = (int) ($baris->get('pemasukan')->total ?? 0);
            $keluar[] = (int) ($baris->get('pengeluaran')->total ?? 0);
        }
        return [
            'labels' => $label,
            'datasets' => [
                ['label' => 'Pemasukan (Rp)', 'data' => $masuk, 'borderColor' => '#16a34a', 'backgroundColor' => '#16a34a', 'tension' => 0.2],
                ['label' => 'Pengeluaran (Rp)', 'data' => $keluar, 'borderColor' => '#dc2626', 'backgroundColor' => '#dc2626', 'tension' => 0.2],
            ],
        ];
    }

    protected function getType(): string
    {
        return 'line';
    }

    protected function getOptions(): array
    {
        return ['scales' => ['y' => ['beginAtZero' => true]]];
    }
}
