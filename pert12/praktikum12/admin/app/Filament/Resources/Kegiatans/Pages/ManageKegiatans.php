<?php
namespace App\Filament\Resources\Kegiatans\Pages;
use App\Filament\Resources\Kegiatans\KegiatanResource;
use Filament\Resources\Pages\ManageRecords;
use Filament\Actions\CreateAction;
class ManageKegiatans extends ManageRecords
{
    protected static string $resource = KegiatanResource::class;
    protected function getHeaderActions(): array { return []; }
}
